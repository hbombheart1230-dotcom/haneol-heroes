shader_type canvas_item;
render_mode blend_premul_alpha;
// 길이 조각난 얼음판이 되어 앞으로 달려 나간다 (RoadFx, 이만주 먼 돌진 30). 넓은 옆 띠는 가운데에서 깨져 퍼지는 판 하나.
// 양옆 조각은 금이 지나간 뒤 차례로 솟았다가 면마다 갈라져 부서진다.
// 네모: UV = px 자리 (y = 0이 띠 가운데). 조각: UV.x <= -10 (RoadFx._shard).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 size_px = vec2(600.0, 110.0);
uniform float age = 0.0;
uniform float run = 0.2;
uniform float life = 0.62;
uniform float seed = 0.0;
uniform float disc = 0.0;  // 1 = 둥근 판 하나
uniform float snap = 0.0;  // 이때까지는 금 없는 온전한 얼음, 그 뒤 한꺼번에 깨진다 (초)
uniform float solid = 0.0;  // 판의 몸이 제 색으로 차는 몫
uniform vec2 up = vec2(0.0, -1.0);
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.9, 0.95, 1.0, 1.0);
uniform vec4 body : source_color = vec4(0.5, 0.8, 0.9, 1.0);
uniform vec4 deep : source_color = vec4(0.2, 0.5, 0.6, 1.0);
uniform vec4 ink : source_color = vec4(0.05, 0.16, 0.22, 1.0);

const vec2 PLATE = vec2(64.0, 42.0);  // 판 하나의 크기 px
uniform float rays = 9.0;              // 퍼지는 꼴: 한 바퀴의 조각 수
const float CORNERS = 13.0;            // 둥근 판의 꼭짓점 수
const float SPIKES = 18.0;             // 필살의 끝(snap): 뾰족한 자락과 파인 골이 번갈아 (짝수)

varying vec2 px;
varying flat float face;
varying flat float gone;
varying flat vec4 tone;

float h1(float v) {
	return fract(sin(v) * 43758.5453);
}

void vertex() {
	px = UV;
	face = 0.0;
	gone = 0.0;
	tone = COLOR;
	if (UV.x < -9.5) {
		face = floor(-UV.x - 10.0 + 0.5) + 1.0;
		float t = age - 0.02 - snap - UV.y * run;             // 금이 이 자리를 지난 뒤
		float stay = 0.12 + 0.05 * COLOR.g;
		float grow = t <= 0.0 ? 0.0 : min(t / 0.05, 1.0) * (1.0 + 0.2 * sin(clamp((t - 0.05) / 0.09, 0.0, 1.0) * PI));
		float b = max(t - stay, 0.0);                  // 부서진 뒤
		gone = clamp(b / 0.2, 0.0, 1.0);
		float a = COLOR.r * TAU;
		VERTEX += up * COLOR.a * 100.0 * grow * (1.0 - 0.75 * gone);
		VERTEX += (vec2(cos(a), sin(a)) * (60.0 + 90.0 * COLOR.b) + up * 70.0) * b - up * 420.0 * b * b;
		if (t <= 0.0 || gone >= 1.0) {
			VERTEX = vec2(0.0);
		}
	}
}

// 판 (i, j)의 제멋대로인 가운데 자리.
vec2 spot(vec2 c) {
	return 0.08 + 0.84 * fract(sin(vec2(dot(c, vec2(12.9898, 78.233)) + seed * 37.7, dot(c, vec2(39.346, 11.135)) + seed * 17.3)) * 43758.5453);
}

// 둥근 판의 꼭짓점 k의 반지름 (몫). 필살의 끝은 자락(짝수)과 골(홀수)이 크게 갈린다.
float corner(float k) {
	float h = h1(k * 4.17 + seed * 23.0);
	if (snap <= 0.0) {
		return 1.0 - 0.26 * h * (1.0 - 0.55 * solid);  // 짙은 얼음은 덜 파여 맞는 자리를 채운다
	}
	return mod(k, 2.0) < 0.5 ? 1.0 - 0.42 * h * h : 0.56 + 0.26 * h;  // 길게 뻗은 것 몇, 나머지는 짧고 얕게 (고르면 만화의 "쾅"처럼 보였다)
}

void fragment() {
	if (face > 0.5) {
		vec3 c = face < 1.5 ? ink.rgb : (face < 2.5 ? mix(deep.rgb, body.rgb, 0.25 + 0.35 * tone.g) : mix(core.rgb, hot.rgb, tone.g));
		float a = 1.0 - gone * gone;
		COLOR = vec4(c * a, a);
	} else {
		// 바닥이 조각난 얼음판이 된다: 판은 옅은 서리, 보이는 금은 판과 판 사이의 어두운 틈 (등뼈에 가지를 단 꼴은 나무뼈로 보였다, 메인 12-25).
		bool spread = disc > 0.5 || size_px.y > 150.0 && size_px.y > size_px.x * 0.5;  // 넓은 띠: 가운데에서 깨져 퍼지는 판 하나
		vec2 half_px = size_px * 0.5;
		// 띠의 긴 가장자리는 곧게 잘리지 않고 모난 이빨로 (띠 안쪽으로만)
		vec2 mid = px - vec2(half_px.x, 0.0);
		float rim;
		if (disc > 0.5) {  // 모난 판: 둘레의 꼭짓점 CORNERS개를 곧은 변으로 잇는다 (각마다 반지름만 섞으면 꽃잎처럼 둥글다)
			float corners = snap > 0.0 ? SPIKES : CORNERS;
			float around = atan(mid.y, mid.x);
			if (snap > 0.0) {
				around += 0.13 * sin(around * 3.0 + seed * 40.0) + 0.07 * sin(around * 5.0 + seed * 71.0);  // 자락 사이를 고르지 않게 (한 바퀴 이음매는 그대로)
			}
			float turn = mod(around / TAU + 0.5, 1.0) * corners;
			float k = min(floor(turn), corners - 1.0);
			float k_next = k + 1.5 > corners ? 0.0 : k + 1.0;
			float r0 = corner(k);
			float r1 = corner(k_next);
			float wedge = TAU / corners;
			float part = (turn - k) * wedge;
			rim = half_px.y * r0 * r1 * sin(wedge) / max(r0 * sin(part) + r1 * sin(wedge - part), 0.01) - length(mid);
			if (solid > 0.0) {  // 짙은 얼음의 둘레는 반듯한 다각형이 아니라 서리가 번진 끝
				float k_px = solid * min(half_px.y / 110.0, 1.0);
				float frost = texture(noise_tex, px.yx / 31.0 - seed).r;
				rim += k_px * ((texture(noise_tex, px / 95.0 + seed).r - 0.5) * 34.0 + (frost - 0.5) * 14.0);
				rim = min(rim, min(half_px.x - abs(mid.x), half_px.y - abs(mid.y)) - k_px * frost * 14.0);  // 그림 네모의 끝에서 곧게 잘리지 않게
			}
		} else {
			float tooth = px.x / 27.0 + (px.y > 0.0 ? 40.0 : 0.0);
			float bite = mix(h1(floor(tooth) * 4.17 + seed * 23.0), h1((floor(tooth) + 1.0) * 4.17 + seed * 23.0), fract(tooth));
			rim = half_px.y - 1.5 - min(half_px.y * 0.2, 14.0) * bite - abs(px.y);
			// 짧은 두 끝도 곧게 잘리지 않게 (12-26): 안쪽으로만 최대 8px
			float nick = px.y / 23.0 + (mid.x > 0.0 ? 80.0 : 60.0);
			float notch = mix(h1(floor(nick) * 4.17 + seed * 23.0), h1((floor(nick) + 1.0) * 4.17 + seed * 23.0), fract(nick));
			rim = min(rim, half_px.x - 1.0 - 7.0 * notch - abs(mid.x));
		}
		vec2 p = px + (vec2(texture(noise_tex, px / 210.0 + seed).r, texture(noise_tex, px.yx / 190.0 - seed).r) - 0.5) * 7.0;
		vec2 u;
		vec2 scale;
		if (spread) {
			vec2 q = p - vec2(half_px.x, 0.0);
			float r = max(length(q), 1.0);
			u = vec2(sqrt(r / length(half_px)) * 3.6, atan(q.y, q.x) / TAU * rays);
			scale = max(vec2(1.1 * r / max(u.x, 0.01), r * TAU / rays), vec2(8.0));
		} else {
			u = (p + vec2(0.0, 10.0 * sin(p.x / 70.0 + seed * 6.0))) / PLATE;
			scale = PLATE;
		}
		vec2 g = floor(u);
		float f1 = 1e9;
		float f2 = 1e9;
		vec4 a = vec4(0.0);  // 가까운 판: 여기서 그 가운데까지 px, 판 번호
		vec4 b = vec4(0.0);
		for (int n = 0; n < 9 && rim > 0.0; n++) {  // 둘레 밖은 셈하지 않는다 (폰)
			vec2 c = g + vec2(float(n % 3) - 1.0, float(n / 3) - 1.0);
			vec2 id = spread ? vec2(c.x, c.y < -0.5 ? c.y + rays : c.y) : c;
			vec2 v = (c + spot(id) - u) * scale;
			float d = dot(v, v);
			if (d < f1) {
				f2 = f1;
				b = a;
				f1 = d;
				a = vec4(v, id);
			} else if (d < f2) {
				f2 = d;
				b = vec4(v, id);
			}
		}
		float edge = abs(dot(a.xy + b.xy, b.xy - a.xy)) * 0.5 / max(length(b.xy - a.xy), 0.01);  // 틈까지 px
		if (spread) {  // 판까지의 자리는 (바깥쪽, 도는 쪽)으로 셌다: 화면의 x·y로 돌려 놓는다
			vec2 er = mid / max(length(mid), 1.0);
			mat2 turned = mat2(er, vec2(-er.y, er.x));
			a.xy = turned * a.xy;
			b.xy = turned * b.xy;
		}
		float after = snap > 0.0 ? max(age - snap, 0.0) : 0.0;
		float heave = after > 0.0 ? exp(-7.0 * after) * abs(cos(17.0 * after)) : 0.0;  // 깨진 뒤 두어 번 들썩이고 멎는다
		if (after > 0.0) {
			float push = h1(a.z * 5.31 + a.w * 8.77 + seed * 61.0) * TAU;
			vec2 off = (b.xy - a.xy) / max(length(b.xy - a.xy), 0.01);
			edge = max(edge + dot(vec2(cos(push), sin(push)), off) * (9.0 * heave + 2.0), 0.0);  // 한쪽 틈은 벌어지고 한쪽은 물린다
		}
		vec2 ca = px + a.xy - vec2(half_px.x, 0.0);
		vec2 cb = px + b.xy - vec2(half_px.x, 0.0);
		float ra = h1(a.z * 7.13 + a.w * 3.71 + seed * 91.0);
		float rb = h1(b.z * 7.13 + b.w * 3.71 + seed * 91.0);
		vec2 out_a = abs(ca) / half_px;
		vec2 out_b = abs(cb) / half_px;
		float far = disc > 0.5 ? length(out_a) : (spread ? max(out_a.x, out_a.y) : out_a.y);
		float far_b = disc > 0.5 ? length(out_b) : (spread ? max(out_b.x, out_b.y) : out_b.y);
		float limit = disc > 0.5 ? 1.4 : (spread ? 0.78 : 0.7);  // 둥근 판은 빈 조각 없이, 끝은 아래 이빨이 자른다
		bool on = far < limit + 0.2 * ra && (out_a.x < 1.0 || disc > 0.5);   // 가장자리는 판 모양대로 들쭉날쭉
		bool next = far_b < limit + 0.2 * rb && (out_b.x < 1.0 || disc > 0.5);
		on = on && rim > 0.0;
		float born = run * (spread ? min(far, 1.0) * 0.9 : clamp((ca.x + half_px.x) / size_px.x, 0.0, 1.0));
		float melt = smoothstep(life * (0.45 + 0.28 * ra), life * (0.7 + 0.28 * ra), age);  // 판마다 따로 스러진다
		float keep = on && age > born ? 1.0 - melt : 0.0;
		float broken = snap > 0.0 ? smoothstep(snap, snap + 0.01, age) : 1.0;
		float flash = snap > 0.0 ? broken * (1.0 - smoothstep(snap + 0.045, snap + 0.08, age)) : 0.0;  // 모든 틈이 한 번에 하얗게 (30틀 폰에서도 한 틀은 온전히)
		float fresh = max(1.0 - smoothstep(0.0, 0.09, age - born), snap > 0.0 ? broken * (1.0 - smoothstep(snap + 0.02, snap + 0.13, age)) : 0.0);  // 생길 때, 깨질 때 번쩍
		// 틈의 굵기: 가운데(뿌리) 6, 중간 3, 끝 1. 틈마다 달라 몇은 실금
		float pair = h1((a.z + b.z) * 5.17 + (a.w + b.w) * 9.31 + seed * 3.0);
		float w = next ? (6.2 * (1.0 - smoothstep(0.0, disc > 0.5 ? 1.5 : 0.85, (far + far_b) * 0.5)) + 1.0) * (0.35 + 0.9 * pair) * (pair < 0.18 ? 0.25 : 1.0) : 1.0;
		w *= broken * (disc > 0.5 ? (snap > 0.0 ? 1.45 : 2.0) : 1.0) * (1.0 + 0.9 * flash);
		w *= mix(1.0, min(half_px.y / 190.0, 1.0), solid);  // 짙은 얼음은 작은 판일수록 금이 가늘다: 먹빛 틈이 몸을 덮지 않게
		float light = clamp(-(a.x * 0.5 + a.y * 0.8) / 40.0, -1.0, 1.0);  // 판마다 한쪽이 밝다
		vec4 o = vec4(mix(mix(body.rgb, deep.rgb, solid * (0.22 + 0.3 * ra) * (1.0 - 0.5 * light)), hot.rgb, max(0.5 - solid * (0.42 - 0.2 * light), 0.0)), 1.0) * clamp(0.85 * solid + 0.16 + 0.12 * ra + 0.08 * light + 0.42 * fresh + 0.3 * (1.0 - broken) + 0.16 * heave * (ra - 0.3), 0.0, 0.72 + 0.22 * solid);  // 깨지기 전의 온전한 얼음은 또렷하게
		float lip = (1.0 - smoothstep(w * 0.5 + 0.5, w * 0.5 + 2.4, edge)) * (light > 0.0 ? 0.9 : 0.5) * mix(0.0, 1.0, broken);
		lip = max(lip, (1.0 - smoothstep(0.6, 2.6, rim)) * 0.7);
		o = vec4(hot.rgb * lip, lip) + o * (1.0 - lip);
		float gap = (1.0 - smoothstep(w * 0.5 - 0.5, w * 0.5 + 0.6, edge)) * smoothstep(1.1, 2.0, w) * 0.95;
		o = vec4(mix(mix(ink.rgb, deep.rgb, 0.45), hot.rgb, flash) * gap, gap) + o * (1.0 - gap);
		if (snap > 0.0 && age < snap) {  // 얼 때: 가운데에서 바깥으로 서리가 깃털처럼 번진다
			float grow = mix(0.3, 1.25, clamp(age / (snap * 0.9), 0.0, 1.0));
			float r = length(mid) / half_px.y + (texture(noise_tex, px / 130.0 + seed).r - 0.5) * 0.5;
			float front = 1.0 - smoothstep(grow - 0.09, grow, r);
			float bloom = front * smoothstep(grow - 0.3, grow - 0.05, r) * 0.6;
			o = (vec4(hot.rgb * bloom, bloom) + o * (1.0 - bloom)) * front;
		}
		COLOR = o * keep;
	}
}
