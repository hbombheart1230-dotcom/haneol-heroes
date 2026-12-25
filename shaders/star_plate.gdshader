shader_type canvas_item;
render_mode blend_premul_alpha;
// 성좌진 남는 별자리 (ConstellationSeam, 30): 별빛이 꽂힌 길의 땅이 들쭉날쭉한 흙 조각으로 갈라지고, 그 틈으로 별빛이 붓 결로 샌다.
// 고동마다 빛이 가운데에서 판의 가장자리까지 번져 맞는 폭을 보인다. 끝에는 틈이 가운데로 아물며 판과 함께 사라지고 별가루 몇 점만 남는다.
// 틈은 늘 빛이고 어두운 금은 없다: 식은 금이 나뭇가지로 보였다 (사용자 12-25). 별자리 하나 = 그리기 한 번.
// 네모: 별자리를 감싸는 것 하나 (마디마다 두면 지그재그라 네 배 넘게 겹쳤다, 독립 검토). UV = 첫 점에서의 px.

const int CAP = 24;  // ConstellationSeam.CAP과 같게
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 pts[CAP];
uniform int count = 2;
uniform float half_px = 51.0;   // 맞는 반 폭 (적 몸까지)
uniform float age = 0.0;
uniform float run = 0.14;       // 영웅 쪽에서 끝 별까지 갈라지는 초
uniform float beat = 9.0;       // 지난 고동부터의 초
uniform float beat_k = 1.0;
uniform float shut = 0.0;       // 0 → 1 아무는 정도
uniform float dust_age = -1.0;  // 별가루가 난 뒤의 초 (0보다 작으면 없음)
uniform float dust_life = 0.85;
uniform float seed = 0.0;
uniform vec2 way = vec2(1.0, 0.0);  // 별자리가 뻗은 쪽: 판은 이쪽으로 길다
uniform vec2 span = vec2(0.0, 500.0);  // 그쪽으로 잰 처음과 끝 px
uniform vec4 hot : source_color = vec4(1.0, 0.96, 0.8, 1.0);
uniform vec4 gold : source_color = vec4(1.0, 0.82, 0.4, 1.0);
uniform vec4 deep : source_color = vec4(0.93, 0.6, 0.2, 1.0);  // 고동 사이에 가라앉은 빛
uniform vec4 pit : source_color = vec4(0.13, 0.065, 0.03, 1.0);   // 틈 안쪽 벽
uniform vec4 sand : source_color = vec4(0.86, 0.66, 0.36, 1.0);   // 빛을 받는 턱

varying vec2 px;

float h1(float v) {
	return fract(sin(v) * 43758.5453);
}

vec2 spot(vec2 c) {
	return 0.1 + 0.8 * fract(sin(vec2(dot(c, vec2(12.9898, 78.233)) + seed * 37.7, dot(c, vec2(39.346, 11.135)) + seed * 17.3)) * 43758.5453);
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / max(dot(d, d), 0.01), 0.0, 1.0));
}

// 별자리의 가장 가까운 마디까지 px.
float reach(vec2 p) {
	float d = 1e9;
	for (int i = 0; i < count - 1; i++) {
		d = min(d, seg(p, pts[i], pts[i + 1]));
	}
	return d;
}

void vertex() {
	px = UV;
}

void fragment() {
	float near = 1e9;  // 별자리의 가장 가까운 마디까지 px
	float star = 1e4;
	for (int i = 0; i < count - 1; i++) {
		near = min(near, seg(px, pts[i], pts[i + 1]));
		star = min(star, length(px - pts[i + 1]));
	}
	if (near > half_px * (dust_age < 0.0 ? 1.12 : 1.55)) {
		discard;
	}
	vec2 side = vec2(-way.y, way.x);
	vec2 q = vec2(dot(px, way), dot(px, side));
	vec4 o = vec4(0.0);
	if (shut < 1.0) {
		// 흙 조각: 크기가 들쭉날쭉하고 (조각마다 무게) 둘레가 갈려 있다. 고른 다각형은 벌집·유리로 보였다 (메인·이미지 검사 12-25)
		// 잡음은 잔결을 뺀 것 (textureLod)으로 휜다: 잔결째 휘면 둘레가 자글거려 번개로 보였다
		vec2 rough = vec2(textureLod(noise_tex, px / 300.0 + seed, 4.0).r, textureLod(noise_tex, px.yx / 270.0 - seed, 4.0).r) - 0.5;
		vec2 fine = vec2(textureLod(noise_tex, px / 110.0 - seed, 3.0).r, textureLod(noise_tex, px.yx / 101.0 + seed, 3.0).r) - 0.5;
		float big = 51.0 * sqrt(half_px / 51.0);  // 조각은 폭보다 천천히 커진다: 넓어지면 조각이 늘어난다. 휘는 px는 그대로
		vec2 plate = big * vec2(0.8, 0.56);          // 작고 촘촘하게: 크면 길 끝에 틈 몇 줄만 남아 잔가지로 보인다
		vec2 u = (q + rough * 25.0 + fine * 10.0) / plate;
		vec2 g = floor(u);
		float f1 = 1e9;
		float f2 = 1e9;
		vec4 a = vec4(0.0);
		vec4 b = vec4(0.0);
		for (int n = 0; n < 9; n++) {
			vec2 c = g + vec2(float(n % 3) - 1.0, float(n / 3) - 1.0);
			vec2 v = (c + spot(c) - u) * plate;
			float d = length(v) - big * 0.3 * h1(c.x * 5.3 + c.y * 11.9 + seed * 7.0);
			if (d < f1) {
				f2 = f1;
				b = a;
				f1 = d;
				a = vec4(v, c);
			} else if (d < f2) {
				f2 = d;
				b = vec4(v, c);
			}
		}
		vec2 to_a = a.xy / max(length(a.xy), 1.0);
		vec2 to_b = b.xy / max(length(b.xy), 1.0);
		float edge = (f2 - f1) / max(length(to_a - to_b), 0.35);  // 틈까지 px
		float ra = h1(a.z * 7.13 + a.w * 3.71 + seed * 91.0);
		float far = near / half_px;
		// 가장자리: 선 없이 바닥으로 스러진다
		float worn = textureLod(noise_tex, px / 190.0 + seed, 3.0).r - 0.5;
		float rim = half_px * (1.08 - 0.22 * h1(ra * 91.7) + 0.45 * worn) - near;
		float fade = smoothstep(0.0, half_px * 0.35, rim);                 // 조각과 틈
		float reach_k = 1.0 - smoothstep(0.94, 1.06, far + 0.1 * worn);    // 고동의 빛은 부서진 데와 상관없이 맞는 폭 끝까지
		float born = run * clamp((q.x - span.x) / max(span.y - span.x, 1.0), 0.0, 1.0);
		float t = age - born;
		float left = t > 0.0 ? 1.0 - smoothstep(0.35, 1.0, clamp(shut * 1.35 - (1.0 - min(far, 1.0)) * 0.35, 0.0, 1.0)) : 0.0;  // 바깥부터 스러진다
		float open = min(max(t, 0.0) / 0.06, 1.0) * (1.0 - smoothstep(0.0, 0.7, shut));  // 틈: 벌어졌다가 가운데로 아문다
		float fresh = exp(-max(t, 0.0) * 9.0);
		// 고동: 빛이 가운데에서 가장자리까지 번지고, 닿은 자리부터 잦아든다
		float front = 1.15 * (1.0 - pow(1.0 - min(beat / 0.13, 1.0), 2.0));
		float lit = (1.0 - smoothstep(front - 0.12, front + 0.05, far)) * exp(-max(beat - 0.11 * far, 0.0) * 7.0) * beat_k;
		float heat = clamp(0.4 + 0.6 * max(fresh, lit), 0.0, 1.0);
		// 조각은 색을 칠하지 않고 바닥을 눌러 어둡게만 한다: 저마다 다른 쪽으로 기울어 땅으로 읽힌다 (정복자의 갈라진 땅 gw_quake_plate와 같은 방법).
		// 어두운 몫은 틈이 아물기 시작하면 빛보다 먼저 사라진다 (open의 제곱)
		float lean = ra * TAU;
		float tilt = dot(-a.xy, vec2(cos(lean), sin(lean))) / half_px;
		float dark = clamp(0.34 + tilt * 1.0 + fine.x * 0.25, 0.0, 0.66) * open * open;
		o = vec4(vec3(0.3, 0.14, 0.04) * dark, dark);
		// 틈: 가운데가 조금 넓고 끝은 실금. 안쪽 벽은 그늘지고, 위로 향한 턱은 새는 빛을 받는다
		float pair = h1((a.z + b.z) * 5.17 + (a.w + b.w) * 9.31 + seed * 3.0);
		vec2 dir = (b.xy - a.xy) / max(length(b.xy - a.xy), 0.01);
		float along = dot(px, vec2(-dir.y, dir.x));
		float press = textureLod(noise_tex, vec2(along / 170.0 - pair * 3.0, pair), 3.0).r;  // 붓이 눌린 굵기
		float hair = texture(noise_tex, vec2(along / 260.0 + pair * 7.0, edge / 26.0 + pair)).r;  // 붓 결: 틈을 따라 길게
		float w = half_px * (0.05 * (1.0 - smoothstep(0.05, 0.95, far)) + 0.045) * (0.7 + 0.5 * pair) * (0.75 + 0.5 * press) * (0.85 + 0.35 * lit) * open;
		float gate = smoothstep(0.5, 2.0, w);
		float wall = (1.0 - smoothstep(w * 0.5, w * 0.5 + 8.0, edge)) * 0.9 * open * open * gate;
		o = vec4(pit.rgb * wall, wall) + o * (1.0 - wall);
		float lip = smoothstep(w * 0.5 + 4.0, w * 0.5 + 8.0, edge) * (1.0 - smoothstep(w * 0.5 + 8.0, w * 0.5 + 13.0, edge)) * max(0.2 - dir.y * 0.8, 0.0) * 0.9 * open * gate;
		o = vec4(sand.rgb * lip, lip) + o * (1.0 - lip);
		// 별빛: 고동 사이에는 호박빛으로 가라앉고, 고동마다 밝아진다
		float gap = (1.0 - smoothstep(w * 0.4, w * 0.6 + 1.2, edge)) * gate * (1.0 - 0.5 * smoothstep(0.45, 0.95, far)) * mix(1.0, smoothstep(0.2, 0.55, hair + 0.25 * heat), 0.35);
		vec3 core = mix(deep.rgb, gold.rgb, smoothstep(0.4, 0.85, heat));
		core = mix(core, hot.rgb, (1.0 - smoothstep(0.0, w * 0.4 + 0.5, edge)) * heat);
		o = mix(o, vec4(core, 0.92), gap * (0.5 + 0.5 * heat));
		o.rgb += gold.rgb * exp(-edge / (half_px * (0.04 + 0.08 * heat))) * (0.5 + 0.8 * hair) * gate * (0.1 + 0.36 * heat);
		o *= left * fade;
		o.rgb += mix(gold.rgb, hot.rgb, 0.3) * lit * max(0.26 + 0.8 * hair, 0.0) * 0.28 * left * reach_k;  // 가장자리까지 번진 빛
		float glow = exp(-star * star / (half_px * half_px * 0.07));
		o.rgb += hot.rgb * glow * (0.04 + 0.28 * max(lit, fresh * 0.6)) * left;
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
