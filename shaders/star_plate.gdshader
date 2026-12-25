shader_type canvas_item;
render_mode blend_premul_alpha;
// 성좌진 남는 별자리 (ConstellationSeam, 30): 별빛이 꽂힌 길의 땅이 들쭉날쭉한 흙 조각으로 갈라지고, 그 틈으로 별빛이 붓 결로 샌다.
// 고동마다 빛이 가운데에서 판의 가장자리까지 번져 맞는 폭을 보인다. 끝에는 틈이 가운데로 아물며 판과 함께 사라지고 별가루 몇 점만 남는다.
// 틈은 늘 빛이고 어두운 금은 없다: 식은 금이 나뭇가지로 보였다 (사용자 12-25). 별자리 하나 = 그리기 한 번.
// 네모: 마디마다 하나. UV = 첫 점에서의 px, COLOR.r = 마디 번호 / 32. 겹친 자리는 가장 가까운 마디만 그린다 (두 겹으로 밝아지지 않게).

const int CAP = 24;  // ConstellationSeam.CAP과 같게
uniform sampler2D noise_tex : repeat_enable, filter_linear;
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

varying vec2 px;
varying flat float link;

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
	link = floor(COLOR.r * 32.0);
}

void fragment() {
	int me = int(link + 0.5);
	float near = 1e9;
	int who = 0;
	float star = 1e4;
	for (int i = 0; i < count - 1; i++) {
		float d = seg(px, pts[i], pts[i + 1]);
		if (d < near - 0.02) {
			near = d;
			who = i;
		}
		star = min(star, length(px - pts[i + 1]));
	}
	if (who != me || near > half_px * 1.2) {
		discard;
	}
	vec2 side = vec2(-way.y, way.x);
	vec2 q = vec2(dot(px, way), dot(px, side));
	vec4 o = vec4(0.0);
	{
		// 흙 조각: 크기가 들쭉날쭉하고 (조각마다 무게) 둘레가 갈려 있다. 고른 다각형은 벌집·유리로 보였다 (메인·이미지 검사 12-25)
		vec2 rough = vec2(texture(noise_tex, px / 230.0 + seed).r, texture(noise_tex, px.yx / 210.0 - seed).r) - 0.5;
		vec2 fine = vec2(texture(noise_tex, px / 62.0 - seed).r, texture(noise_tex, px.yx / 57.0 + seed).r) - 0.5;
		vec2 plate = half_px * vec2(1.25, 0.8);
		vec2 u = (q + rough * half_px * 0.5 + fine * half_px * 0.16) / plate;
		vec2 g = floor(u);
		float f1 = 1e9;
		float f2 = 1e9;
		vec4 a = vec4(0.0);
		vec4 b = vec4(0.0);
		for (int n = 0; n < 9; n++) {
			vec2 c = g + vec2(float(n % 3) - 1.0, float(n / 3) - 1.0);
			vec2 v = (c + spot(c) - u) * plate;
			float d = length(v) - half_px * 0.42 * h1(c.x * 5.3 + c.y * 11.9 + seed * 7.0);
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
		float edge = (f2 - f1) * 0.5;  // 틈까지 px (어림)
		float ra = h1(a.z * 7.13 + a.w * 3.71 + seed * 91.0);
		float far = near / half_px;
		// 가장자리: 선 없이 바닥으로 스러진다
		float worn = texture(noise_tex, px / 150.0 + seed).r - 0.5;
		float rim = half_px * (1.05 - 0.25 * h1(ra * 91.7) + 0.55 * worn) - near;
		float fade = smoothstep(0.0, half_px * 0.45, rim);                 // 조각과 틈
		float reach_k = smoothstep(-half_px * 0.1, half_px * 0.12, rim);   // 고동의 빛은 맞는 폭 끝까지
		float born = run * clamp((q.x - span.x) / max(span.y - span.x, 1.0), 0.0, 1.0);
		float t = age - born;
		float left = t > 0.0 ? 1.0 - smoothstep(0.35, 1.0, clamp(shut * 1.35 - (1.0 - min(far, 1.0)) * 0.35, 0.0, 1.0)) : 0.0;  // 바깥부터 스러진다
		float open = min(max(t, 0.0) / 0.06, 1.0) * (1.0 - smoothstep(0.0, 0.7, shut));  // 틈: 벌어졌다가 가운데로 아문다
		float fresh = exp(-max(t, 0.0) * 9.0);
		// 고동: 빛이 가운데에서 가장자리까지 번지고, 닿은 자리부터 잦아든다
		float front = 1.15 * (1.0 - pow(1.0 - min(beat / 0.13, 1.0), 2.0));
		float lit = (1.0 - smoothstep(front - 0.12, front + 0.05, far)) * exp(-max(beat - 0.11 * far, 0.0) * 7.0) * beat_k;
		float heat = clamp(0.4 + 0.6 * max(fresh, lit), 0.0, 1.0);
		// 조각은 색을 칠하지 않는다: 기운 쪽만 바닥이 살짝 눌려 어둡고, 틈의 빛을 받는 턱이 밝다 (정복자의 갈라진 땅 gw_quake_plate와 같은 방법)
		float lean = ra * TAU;
		float tilt = dot(-a.xy, vec2(cos(lean), sin(lean))) / half_px;
		float dark = clamp(max(tilt, 0.0) * 0.2 + fine.x * 0.06, 0.0, 0.16) * open;
		o = vec4(vec3(0.3, 0.14, 0.04) * dark, dark);
		// 틈의 별빛: 가운데가 넓고 끝은 실금, 붓이 지나간 듯 진했다 갈라졌다 한다
		float pair = h1((a.z + b.z) * 5.17 + (a.w + b.w) * 9.31 + seed * 3.0);
		vec2 dir = normalize(b.xy - a.xy + vec2(0.001, 0.0));
		float along = dot(px, vec2(-dir.y, dir.x));
		float hair = texture(noise_tex, vec2(along / 210.0 + pair * 7.0, edge / 15.0 + pair)).r;  // 틈을 따라 길게 늘인 결
		float press = texture(noise_tex, vec2(along / 130.0 - pair * 3.0, pair)).r;
		float w = half_px * (0.2 * (1.0 - smoothstep(0.0, 0.95, far)) + 0.03) * (0.25 + 1.1 * pair) * (0.45 + 1.1 * press) * (0.85 + 0.35 * lit) * open;
		float gap = (1.0 - smoothstep(w * 0.35, w * 0.6 + 1.2, edge)) * smoothstep(0.5, 2.0, w) * smoothstep(0.22, 0.5, hair + 0.3 * heat);
		float leak = exp(-edge / (half_px * (0.05 + 0.09 * heat))) * (0.3 + 1.1 * hair) * smoothstep(0.5, 2.0, w);
		vec3 core = mix(gold.rgb, hot.rgb, (1.0 - smoothstep(0.0, w * 0.4 + 0.5, edge)) * heat);
		o = mix(o, vec4(core, 0.92), gap * (0.6 + 0.4 * heat));
		o.rgb += gold.rgb * leak * (0.12 + 0.42 * heat);
		o *= left * fade;
		o.rgb += mix(gold.rgb, hot.rgb, 0.3) * lit * (0.1 + 0.3 * hair) * 0.55 * left * reach_k;  // 가장자리까지 번진 빛
		float glow = exp(-star * star / (half_px * half_px * 0.07));
		o.rgb += hot.rgb * glow * (0.04 + 0.28 * max(lit, fresh * 0.6)) * left;
	}
	if (dust_age >= 0.0) {  // 별가루: 마디를 따라 몇 점, 천천히 뜨며 깜박인다
		vec2 p = px + vec2(0.0, 26.0 * dust_age);
		float cell = half_px * 1.15;
		vec2 k = floor(p / cell);
		float n = k.x * 3.31 + k.y * 7.77 + seed * 11.0;
		float h = h1(n);
		vec2 at = (k + 0.2 + 0.6 * vec2(h1(n * 1.7 + 2.0), h1(n * 2.3 + 5.0))) * cell;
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
