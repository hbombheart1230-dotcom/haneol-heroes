shader_type canvas_item;
render_mode blend_premul_alpha;
// 성좌진 남는 별자리 (ConstellationSeam, 30): 별빛이 꽂힌 길의 땅이 들쭉날쭉한 조각으로 갈라져 검은 먹선이 되고 (사용자 12-25 "검은색 선으로"),
// 때리는 고동의 순간에만 틈 안에서 금빛이 터져 맞는 폭까지 번졌다 꺼진다. 끝에는 바깥부터 안쪽으로 아물고 별가루 몇 점만 남는다.
// 먹선은 굵기를 눌러 고르게 하고 그물로 닫는다: 굵은 줄기나 끊긴 가지는 나뭇가지로 보였다 (사용자 12-25). 별자리 하나 = 그리기 한 번.
// 네모: 별자리를 감싸는 것 하나 (마디마다 두면 지그재그라 네 배 넘게 겹쳤다, 독립 검토). UV = 첫 점에서의 px.

const int CAP = 24;  // ConstellationSeam.CAP과 같게
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D brush_tex : repeat_disable, filter_linear;  // 있는 붓 획 (brush_line: 왼쪽이 굵고 오른쪽 끝이 가늘다)
uniform vec2 pts[CAP];
uniform int count = 2;
uniform float half_px = 51.0;   // 맞는 반 폭 (적 몸까지)
uniform float age = 0.0;
uniform float run = 0.14;       // 영웅 쪽에서 끝 별까지 갈라지는 초
uniform float grow = 0.06;      // 한 자리가 다 벌어지는 초
uniform float beat = 9.0;       // 지난 고동부터의 초
uniform float beat_k = 1.0;
uniform float shut = 0.0;       // 0 → 1 아무는 정도
uniform float dust_age = -1.0;  // 별가루가 난 뒤의 초 (0보다 작으면 없음)
uniform float dust_life = 0.85;
uniform float seed = 0.0;
uniform float calm = 0.0;        // 1 = 먹금이 가늘다 (짝패의 글자가 찍히는 동안). 먹이 덮던 데로 고동의 금빛이 번지지 않게 빛도 줄인다
uniform float clear = 0.0;       // 1 = 글자가 다 찍혔다: 금·눌린 조각·번진 빛이 함께 걷힌다
uniform float whole = 0.0;       // 1 = 완성: 금이 줄 전체로 이어지고 가운데가 굵다
uniform vec2 way = vec2(1.0, 0.0);  // 별자리가 뻗은 쪽: 판은 이쪽으로 길다
uniform vec2 span = vec2(0.0, 500.0);  // 그쪽으로 잰 처음과 끝 px
uniform vec4 hot : source_color = vec4(1.0, 0.96, 0.8, 1.0);
uniform vec4 gold : source_color = vec4(1.0, 0.8, 0.34, 1.0);
uniform vec4 ink : source_color = vec4(0.055, 0.04, 0.032, 1.0);
uniform vec4 pit : source_color = vec4(0.13, 0.065, 0.03, 1.0);   // 틈 안쪽 벽
uniform vec4 sand : source_color = vec4(0.86, 0.66, 0.36, 1.0);   // 빛을 받는 턱

varying vec2 px;

float h1(float v) {
	return fract(sin(v) * 43758.5453);
}

vec2 spot(vec2 c) {
	return 0.1 + 0.8 * fract(sin(vec2(dot(c, vec2(12.9898, 78.233)) + seed * 37.7, dot(c, vec2(39.346, 11.135)) + seed * 17.3)) * 43758.5453);
}

// 마디까지 거리의 제곱.
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	vec2 v = p - a - d * clamp(dot(p - a, d) / max(dot(d, d), 0.01), 0.0, 1.0);
	return dot(v, v);
}

// 별자리의 가장 가까운 마디까지 px.
float reach(vec2 p) {
	float d = 1e9;
	for (int i = 0; i < count - 1; i++) {
		d = min(d, seg(p, pts[i], pts[i + 1]));
	}
	return sqrt(d);
}

void vertex() {
	px = UV;
}

void fragment() {
	float near = 1e9;  // 별자리의 가장 가까운 마디까지 px
	float star = 1e9;  // 가장 가까운 별까지 px의 제곱
	for (int i = 0; i < count - 1; i++) {
		near = min(near, seg(px, pts[i], pts[i + 1]));
		vec2 v = px - pts[i + 1];
		star = min(star, dot(v, v));
	}
	near = sqrt(near);
	if (near > half_px * (dust_age < 0.0 ? 1.31 : 1.55)) {
		discard;
	}
	vec2 side = vec2(-way.y, way.x);
	vec2 q = vec2(dot(px, way), dot(px, side));
	vec4 o = vec4(0.0);
	float far = near / half_px;
	float born = run * clamp((q.x - span.x) / max(span.y - span.x, 1.0), 0.0, 1.0);
	float t = age - born;
	float heal = 1.0 - smoothstep(0.0, 1.0, (shut * 1.5 - (1.0 - min(far, 1.0))) / 0.5);  // 바깥부터 안쪽으로 아문다
	float open = t > 0.0 ? min(t / grow, 1.0) * heal : 0.0;
	if (open > 0.0) {  // 아직 안 갈라졌거나 다 아문 데는 조각을 안 센다
		// 흙 조각: 크기가 들쭉날쭉하고 (조각마다 무게) 둘레가 갈려 있다. 고른 다각형은 벌집·유리로 보였다 (메인·이미지 검사 12-25)
		// 잡음은 잔결을 뺀 것 (textureLod)으로 휜다: 잔결째 휘면 둘레가 자글거려 번개로 보였다
		vec2 rough = vec2(textureLod(noise_tex, px / 300.0 + seed, 4.0).r, textureLod(noise_tex, px.yx / 270.0 - seed, 4.0).r) - 0.5;
		vec2 fine = vec2(textureLod(noise_tex, px / 110.0 - seed, 3.0).r, textureLod(noise_tex, px.yx / 101.0 + seed, 3.0).r) - 0.5;
		float big = 51.0 * sqrt(half_px / 51.0);  // 조각은 폭보다 천천히 커진다: 넓어지면 조각이 늘어난다. 휘는 px는 그대로
		vec2 plate = big * vec2(0.8, 0.56);          // 작고 촘촘하게: 크면 길 끝에 틈 몇 줄만 남아 잔가지로 보인다
		vec2 bend = vec2(sin(q.y / 15.0 + seed * 9.0 + rough.x * 5.0), sin(q.x / 17.0 + seed * 5.0 + rough.y * 5.0)) * 6.5;  // 잔떨림이 아니라 길고 매끈한 물결
		vec2 u = (q + rough * 25.0 + fine * 5.0 + bend) / plate;  // 금이 곧은 변이 아니라 붓처럼 휜다 (사용자 12-26 "너무 각졌어")
		vec2 g = floor(u);
		float f1 = 1e9;
		float f2 = 1e9;
		float f3 = 1e9;
		vec4 a = vec4(0.0);
		vec4 b = vec4(0.0);
		for (int n = 0; n < 9; n++) {
			vec2 c = g + vec2(float(n % 3) - 1.0, float(n / 3) - 1.0);
			vec2 v = (c + spot(c) - u) * plate;
			float d = length(v) - big * 0.3 * h1(c.x * 5.3 + c.y * 11.9 + seed * 7.0);
			if (d < f1) {
				f3 = f2;
				f2 = f1;
				b = a;
				f1 = d;
				a = vec4(v, c);
			} else if (d < f2) {
				f3 = f2;
				f2 = d;
				b = vec4(v, c);
			} else {
				f3 = min(f3, d);
			}
		}
		vec2 to_a = a.xy / max(length(a.xy), 1.0);
		vec2 to_b = b.xy / max(length(b.xy), 1.0);
		float round_px = big * 0.24;  // 세 금이 만나는 꼭짓점을 둥글린다
		float corner = max(round_px - (f3 - f2), 0.0) / round_px;
		float edge = max(f2 - f1 - corner * corner * round_px * 0.2, 0.0) / max(length(to_a - to_b), 0.35);  // 틈까지 px
		float ra = h1(a.z * 7.13 + a.w * 3.71 + seed * 91.0);
		// 가장자리: 선 없이 바닥으로 스러진다
		float worn = textureLod(noise_tex, px / 190.0 + seed, 3.0).r - 0.5;
		float rim = half_px * (1.08 - 0.22 * h1(ra * 91.7) + mix(0.45, 0.12, whole) * worn) - near;
		float fade = smoothstep(0.0, half_px * 0.35, rim);                 // 조각과 틈
		float reach_k = 1.0 - smoothstep(0.94, 1.06, far + 0.1 * worn);    // 고동의 빛은 부서진 데와 상관없이 맞는 폭 끝까지
		// 고동: 빛이 가운데에서 맞는 폭 끝까지 번지고, 닿은 자리부터 잦아든다. 갈라지는 순간에도 한 번
		float front = 1.2 * (1.0 - pow(1.0 - min(beat / 0.11, 1.0), 2.0));
		float lit = (1.0 - smoothstep(front - 0.18, front + 0.04, far)) * exp(-max(beat - 0.09 * far, 0.0) * 9.0) * beat_k;
		lit = max(lit, t > 0.0 ? exp(-t * 9.0) : 0.0);
		// 조각은 색을 칠하지 않고 바닥을 눌러 어둡게만 한다: 저마다 다른 쪽으로 기울어 땅으로 읽힌다 (정복자의 갈라진 땅 gw_quake_plate와 같은 방법).
		float lean = ra * TAU;
		float tilt = dot(-a.xy, vec2(cos(lean), sin(lean))) / half_px;
		float dark = clamp(0.26 + tilt * 0.9 + fine.x * 0.25, 0.0, 0.52) * open;
		o = vec4(vec3(0.3, 0.14, 0.04) * dark, dark);
		// 틈: 조각과 조각 사이마다 붓 획 하나 — 굵게 들어가 가늘게 빠지고 옆이 갈라진다. 가장 굵은 데도 줄기가 되지 않게
		float pair = h1((a.z + b.z) * 5.17 + (a.w + b.w) * 9.31 + seed * 3.0);
		float soak = smoothstep(0.0, half_px * 0.5, half_px * (1.1 - mix(0.55, 0.25, whole) * h1(pair * 57.3) + 0.3 * worn) - near);  // 금마다 다른 길이로 땅에 스며든다
		vec2 dir = (b.xy - a.xy) / max(length(b.xy - a.xy), 0.01);                                // 이웃 조각 쪽 (뻗은 쪽으로 돌린 좌표)
		float up = way.y * dir.x + side.y * dir.y;                                                // 그 방향의 화면 위아래
		float turn = h1(a.z * 3.17 + a.w * 7.77) < h1(b.z * 3.17 + b.w * 7.77) ? 1.0 : -1.0;      // 두 조각이 같은 획의 위아래를 나눠 그린다
		vec2 line_way = vec2(-dir.y, dir.x) * turn;                                               // 획이 가는 쪽 (틈의 양쪽에서 같다)
		float along = dot(q, line_way);
		float press = textureLod(noise_tex, vec2(along / 170.0 - pair * 3.0, pair), 3.0).r;
		float hair = textureLod(noise_tex, vec2(along / 260.0 + pair * 7.0, edge / 26.0 + pair), 0.0).r;
		float w = half_px * (0.05 * (1.0 - smoothstep(0.05, 0.95, far)) + 0.065) * (0.6 + 0.65 * pair) * (0.5 + press) * (1.0 + 0.35 * lit) * open;
		float gate = smoothstep(0.5, 2.0, w) * soak;
		float torn = edge + (hair - 0.5) * 2.5;  // 조각의 모서리는 부서진 흙처럼
		float wall = (1.0 - smoothstep(w * 0.5, w * 0.5 + 5.0, torn)) * 0.25 * gate;
		o = vec4(pit.rgb * wall, wall) + o * (1.0 - wall);
		float lip = smoothstep(w * 0.5 + 2.5, w * 0.5 + 5.0, torn) * (1.0 - smoothstep(w * 0.5 + 5.0, w * 0.5 + 10.0, torn)) * max(0.2 - up * 0.8, 0.0) * 0.6 * gate;
		o = vec4(sand.rgb * lip, lip) + o * (1.0 - lip);
		float run_at = -dot(a.xy + b.xy, line_way) * 0.5;  // 이 틈의 가운데에서 획을 따라 px
		float thick = max(half_px * 0.13 * (0.75 + 0.5 * pair) * (0.7 + 0.6 * press) * (1.0 + 0.15 * whole * (1.0 - smoothstep(0.1, 0.45, far))) * open * (1.0 - 0.62 * calm), 0.01);
		vec2 uv = vec2(max(0.4 + (pair < 0.5 ? 1.0 : -1.0) * run_at / (big * 1.4), 0.04), 0.5 + turn * edge / (2.0 * thick));
		vec4 hairs = textureLod(brush_tex, uv, 0.0);
		float line = uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0 ? hairs.a * 0.95 * smoothstep(0.2, 1.5, thick) * soak : 0.0;
		o = vec4((ink.rgb + (1.0 - hairs.r) * 0.25) * line, line) + o * (1.0 - line);
		o *= 1.0 - 0.8 * clear;
		float glow = (1.0 - 0.5 * calm) * (1.0 - 0.8 * clear);
		// 고동의 금빛: 먹선 안쪽에서 가늘게 터진다
		float cw = w * 0.42 * sqrt(lit);
		float core = (1.0 - smoothstep(cw * 0.5, cw * 0.5 + 1.2, edge)) * gate * smoothstep(0.16, 0.5, lit);  // 꺼지면 완전한 먹 (옅은 금이 남으면 올리브빛으로 탁하다)
		o = mix(o, vec4(mix(gold.rgb, hot.rgb, (1.0 - smoothstep(0.0, cw * 0.35 + 0.4, edge)) * lit), 1.0), core);
		o.rgb += gold.rgb * exp(-edge / (half_px * (0.05 + 0.1 * lit))) * gate * lit * smoothstep(0.08, 0.35, lit) * 0.6 * (0.6 + 0.8 * hair) * glow;
		o *= heal * fade;
		o.rgb += mix(gold.rgb, hot.rgb, 0.3) * lit * (0.26 + 0.8 * hair) * 0.36 * open * reach_k * glow;  // 맞는 폭 끝까지 번진 빛
		o.rgb += hot.rgb * exp(-star / (half_px * half_px * 0.07)) * 0.4 * lit * open;     // 박힌 별 자리
	}
	if (dust_age >= 0.0) {  // 별가루: 마디를 따라 몇 점, 천천히 뜨며 깜박인다
		vec2 p = px + vec2(0.0, 26.0 * dust_age);
		float cell = half_px * 1.15;
		vec2 k = floor(p / cell);
		float n = k.x * 3.31 + k.y * 7.77 + seed * 11.0;
		float h = h1(n);
		vec2 at = (k + 0.36 + 0.28 * vec2(h1(n * 1.7 + 2.0), h1(n * 2.3 + 5.0))) * cell;
		if (h > 0.45 && reach(at) < half_px * 0.7) {
			vec2 v = abs(p - at);
			float dl = clamp(dust_age / (dust_life * (0.6 + 0.4 * h)), 0.0, 1.0);
			float size = (11.0 + 9.0 * h1(n * 1.9)) * (1.0 - 0.4 * dl);
			float s = 1.0 - (sqrt(v.x / size) + sqrt(v.y / size));
			float m = smoothstep(0.0, 0.25, s) + 0.35 * exp(-dot(v, v) / (size * size * 0.2));
			m *= smoothstep(0.0, 0.1, dl) * (1.0 - dl * dl) * (0.7 + 0.3 * sin(dust_age * 24.0 + h * 40.0));
			o += vec4(hot.rgb, 0.6) * min(m, 1.0) * (1.0 - o.a * 0.5);
		}
	}
	COLOR = o;
}
