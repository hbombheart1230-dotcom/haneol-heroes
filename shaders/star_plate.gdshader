shader_type canvas_item;
render_mode blend_premul_alpha;
// 성좌진 남는 별자리 (ConstellationSeam, 30): 별빛이 꽂힌 길이 긴 판 몇 장으로 갈라져 어긋나고, 그 틈으로 별빛이 샌다.
// 고동마다 빛이 가운데에서 판의 가장자리까지 번져 맞는 폭을 보인다. 끝에는 틈이 가운데로 아물며 판과 함께 사라지고 별가루 몇 점만 남는다.
// 어두운 색은 쓰지 않는다: 식은 금이 나뭇가지로 보였다 (사용자 12-25). 별자리 하나 = 그리기 한 번.
// 네모: 마디마다 하나. UV = 첫 점에서의 px, COLOR.r = 마디 번호 / 32. 겹친 자리는 가장 가까운 마디만 그린다 (두 겹으로 밝아지지 않게).

const int CAP = 24;  // ConstellationSeam.CAP과 같게
uniform vec2 pts[CAP];
uniform int count = 2;
uniform float half_px = 51.0;   // 맞는 반 폭 (적 몸까지)
uniform float age = 0.0;
uniform float run = 0.14;       // 영웅 쪽에서 끝 별까지 갈라지는 초
uniform float beat = 9.0;       // 지난 고동부터의 초
uniform float beat_k = 1.0;
uniform float shut = 0.0;       // 0 → 1 아무는 정도
uniform float dust_age = -1.0;  // 별가루가 난 뒤의 초 (0보다 작으면 없음)
uniform float dust_life = 0.6;
uniform float seed = 0.0;
uniform vec4 hot : source_color = vec4(1.0, 0.96, 0.8, 1.0);
uniform vec4 gold : source_color = vec4(1.0, 0.82, 0.4, 1.0);
uniform vec4 body : source_color = vec4(0.96, 0.86, 0.6, 1.0);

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

void vertex() {
	px = UV;
	link = floor(COLOR.r * 32.0);
}

void fragment() {
	int me = int(link + 0.5);
	float near = 1e9;
	int who = 0;
	float other = 1e9;     // 둘째로 가까운 마디
	float star = length(px - pts[0]) + 1e4;
	float before = 0.0;    // 이 마디 앞까지의 길이
	float total = 0.0;
	for (int i = 0; i < count - 1; i++) {
		float d = seg(px, pts[i], pts[i + 1]);
		if (d < near - 0.02) {
			other = near;
			near = d;
			who = i;
		} else {
			other = min(other, d);
		}
		star = min(star, length(px - pts[i + 1]));
		float l = length(pts[i + 1] - pts[i]);
		before += i < me ? l : 0.0;
		total += l;
	}
	vec2 way = pts[me + 1] - pts[me];
	float len = max(length(way), 1.0);
	way /= len;
	vec2 side = vec2(-way.y, way.x);
	vec2 q = vec2(dot(px - pts[me], way), dot(px - pts[me], side));
	vec4 o = vec4(0.0);
	if (who == me) {
		// 긴 판: 폭에 두세 장, 길이는 폭보다 길게
		vec2 plate = half_px * vec2(2.0, 0.8);
		vec2 u = vec2(before + q.x, q.y) / plate;
		vec2 g = floor(u);
		float f1 = 1e9;
		float f2 = 1e9;
		vec4 a = vec4(0.0);
		vec4 b = vec4(0.0);
		for (int n = 0; n < 9; n++) {
			vec2 c = g + vec2(float(n % 3) - 1.0, float(n / 3) - 1.0);
			vec2 v = (c + spot(c) - u) * plate;
			float d = dot(v, v);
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
		float edge = abs(dot(a.xy + b.xy, b.xy - a.xy)) * 0.5 / max(length(b.xy - a.xy), 0.01);
		if (q.x > 0.0 && q.x < len) {
			edge = min(edge, (other - near) * 0.6);  // 마디가 꺾이는 자리도 판의 틈
		}
		vec2 ca = q + a.xy;
		float ra = h1(a.z * 7.13 + a.w * 3.71 + seed * 91.0);
		float far_a = length(vec2(max(max(-ca.x, ca.x - len), 0.0), ca.y)) / half_px;
		float far = near / half_px;
		// 가장자리는 판 모양대로, 모난 이빨로 (판정 폭 안팎 조금)
		float tooth = (before + q.x) / (half_px * 0.62) + (q.y > 0.0 ? 40.0 : 0.0);
		float bite = mix(h1(floor(tooth) * 4.17 + seed * 23.0), h1((floor(tooth) + 1.0) * 4.17 + seed * 23.0), fract(tooth));
		float rim = half_px * (1.04 - 0.2 * bite) - near;
		float born = run * clamp((before + ca.x) / max(total, 1.0), 0.0, 1.0);
		float t = age - born;
		float heal = clamp(shut * 1.35 - (1.0 - min(far_a, 1.0)) * 0.35, 0.0, 1.0);  // 바깥 판부터 스러진다
		float on = far_a < 1.0 && t > 0.0 ? smoothstep(0.0, 1.5, rim) * (1.0 - smoothstep(0.25, 1.0, heal)) : 0.0;
		float fresh = exp(-max(t, 0.0) * 9.0);
		// 고동: 빛이 가운데에서 가장자리까지 번지고, 닿은 자리부터 잦아든다
		float front = 1.15 * (1.0 - pow(1.0 - min(beat / 0.13, 1.0), 2.0));
		float lit = smoothstep(front + 0.05, front - 0.12, far) * exp(-max(beat - 0.11 * far, 0.0) * 7.0) * beat_k;
		float heat = clamp(0.42 + 0.58 * max(fresh, lit), 0.0, 1.0);
		// 틈: 가운데가 넓고 끝은 실금. 아물 때는 틈의 가운데로 좁아진다
		float pair = h1((a.z + b.z) * 5.17 + (a.w + b.w) * 9.31 + seed * 3.0);
		float w = half_px * (0.15 * (1.0 - smoothstep(0.05, 0.95, far)) + 0.035) * (0.55 + 0.75 * pair) * min(max(t, 0.0) / 0.05, 1.0);
		w *= (0.8 + 0.35 * lit) * (1.0 - smoothstep(0.0, 0.8, shut));
		float gap = 1.0 - smoothstep(w * 0.5 - 0.6, w * 0.5 + 0.6, edge);
		gap *= smoothstep(0.4, 1.6, w);
		float leak = exp(-max(edge - w * 0.5, 0.0) / (half_px * (0.07 + 0.1 * heat))) * smoothstep(0.4, 1.6, w);
		float light = clamp(-(a.x * way.x + a.y * side.x + a.x * way.y * 1.4 + a.y * side.y * 1.4) / (half_px * 0.8), -1.0, 1.0);  // 판마다 기운 쪽이 밝다
		float slab = 0.13 + 0.09 * ra + 0.07 * light + 0.12 * fresh;
		o = vec4(body.rgb, 1.0) * clamp(slab, 0.0, 0.5);
		float lip = (1.0 - smoothstep(w * 0.5 + 0.4, w * 0.5 + 2.2, edge)) * max(light, 0.0) * 0.5;
		lip = max(lip, (1.0 - smoothstep(0.8, 3.0, rim)) * (0.22 + 0.6 * lit));
		o = vec4(hot.rgb * lip, lip) + o * (1.0 - lip);
		o.rgb += mix(gold.rgb, hot.rgb, 0.35) * lit * 0.34;                // 가장자리까지 번진 빛
		o.rgb += gold.rgb * leak * (0.2 + 0.5 * heat);
		vec3 core = mix(gold.rgb, hot.rgb, smoothstep(w * 0.42, w * 0.1, edge) * heat);
		o = mix(o, vec4(core, 0.9), gap * (0.55 + 0.45 * heat));
		o *= on;
		float glow = exp(-star * star / (half_px * half_px * 0.16));
		o.rgb += hot.rgb * glow * (0.12 + 0.5 * max(lit, fresh * 0.6)) * on;
	}
	if (dust_age >= 0.0) {  // 별가루: 마디를 따라 몇 점, 천천히 뜨며 깜박인다
		vec2 p = px + vec2(0.0, 26.0 * dust_age);
		vec2 r = vec2(dot(p - pts[me], way), dot(p - pts[me], side));
		float cell = half_px * 1.1;
		float k = floor((before + r.x) / cell);
		float h = h1(k * 3.31 + seed * 11.0);
		vec2 at = vec2((k + 0.25 + 0.5 * h1(k * 9.7 + seed)) * cell - before, (h1(k * 5.3 + seed * 7.0) - 0.5) * half_px * 1.2);
		if (h > 0.35 && at.x > 0.0 && at.x < len) {
			vec2 v = abs((r.x - at.x) * way + (r.y - at.y) * side);
			float dl = clamp(dust_age / (dust_life * (0.6 + 0.4 * h)), 0.0, 1.0);
			float size = (6.0 + 6.0 * h1(k * 1.9 + seed)) * (1.0 - 0.5 * dl);
			float s = 1.0 - (sqrt(v.x / size) + sqrt(v.y / size));
			float m = smoothstep(0.0, 0.25, s) + 0.35 * exp(-dot(v, v) / (size * size * 0.2));
			m *= smoothstep(0.0, 0.15, dl) * (1.0 - dl) * (0.7 + 0.3 * sin(dust_age * 24.0 + h * 40.0));
			o += vec4(hot.rgb, 0.6) * min(m, 1.0) * (1.0 - o.a * 0.5);
		}
	}
	COLOR = o;
}
