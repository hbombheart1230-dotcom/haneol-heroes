shader_type canvas_item;
render_mode blend_premul_alpha;
// 통째로 들리는 땅덩이 (GwLiftSlab, 짝패 무너지는 땅, 37): 갈라진 땅이 한 덩이로 번쩍 들렸다가 쾅 떨어지며 조각마다 튀고, 금만 남는다.
// 윗면은 그 자리 바닥 그대로 (금도 그대로 실려 올라간다), 밑으로 두꺼운 흙, 비워진 자리에는 짙은 그늘.
// UV = 땅에서의 px, COLOR = (조각의 제멋대로 값, 덩이의 바깥 변이면 1, 흙 단면이 빛 받는 몫), CUSTOM0 = (변에서 안쪽으로 px · 단면: 위 0 → 밑 1, 갈래 (0 비워진 자리 · 1 흙 단면 · 2 윗면 · 3 둘레에 번지는 그늘 · 4 뒤쪽 테두리의 밝은 결 · 5 떨어질 때의 흙먼지: 첫째 셋째가 그 안의 자리 -1~1), 단면의 두께 px).

uniform float t = 0.0;
#include "res://shaders/gw_lifted.gdshaderinc"
uniform vec2 from = vec2(0.0);  // 친 자리: 땅의 금이 여기서 바깥으로 벌어지고 (뇌진격의 별 모양 금 대신), 가운데는 눌려 꺼진다
uniform vec2 way = vec2(0.0, -1.0);  // 나아가는 쪽: 이쪽이 늦게, 높이 들린다
uniform float near = -270.0;    // 그쪽으로 잰 가까운 끝과 먼 끝 (px)
uniform float far = 270.0;
uniform float mid = 0.0;        // 덩이의 가로 가운데
uniform float seal = 0.0;       // 옥새가 찍혀 있으면 그 반 변: 그 밑에는 금이 없다

const float HIGH = 124.0;  // GwLiftSlab와 같은 수
const float LOW = 0.86;
const float RISE = 0.10;
const float LATE = 0.04;
const float FALL_AT = 0.42;
const float DROP = 0.09;
const float SEEP = 0.30;
const float SPLIT = 10.0;  // 떨어지며 둘레의 금이 벌어지는 폭 (px, 조각마다 이쪽 몫)

varying flat float kind;
varying flat float rnd;
varying flat vec3 dirt;
varying flat float lit;
varying float rim;
varying float inner;
varying vec2 px;
varying vec3 glow;
varying float up;
varying float wall;
varying float dim;
varying flat vec2 spot;  // 들린 동안 영웅의 발밑에 있는 땅 (영웅은 들리지 않는다)

float along(vec2 p) {
	return clamp((dot(p, way) - near) / max(far - near, 1.0), 0.0, 1.0);
}

// 들린 몫 (GwLiftSlab.risen과 같은 셈): 확 들리고, 꼭대기에서 아주 조금 더 오르다 처지고, 더 빠르게 떨어진다
float risen(float k) {
	float a = t - LATE * k;
	if (a <= 0.0) {
		return 0.0;
	}
	float h = 0.9 * (1.0 - pow(1.0 - min(a / RISE, 1.0), 3.0)) + 0.1 * sin(PI * clamp((a - 0.6 * RISE) / 0.3, 0.0, 1.0));
	float d = clamp((t - FALL_AT) / DROP, 0.0, 1.0);
	return h * (1.0 - d * d);
}

// 찍은 자리에서 r(닿는 끝 = 1)만큼 떨어진 금이 벌어진 몫: 찍는 순간 확 번지고, 이어 솟음(뇌진격 완성)과 함께 둘레까지 간다. 가운데가 가장 깊다
float torn_at(float r) {
	float go = 0.75 * (1.0 - pow(1.0 - min(t / 0.08, 1.0), 3.0)) + 0.6 * smoothstep(0.2, 0.42, t);
	return smoothstep(0.0, 0.16, go - r) * pow(1.0 - smoothstep(0.0, 1.05, r), 1.4);
}

void vertex() {
	kind = CUSTOM0.y;
	inner = CUSTOM0.x;
	rnd = COLOR.r;
	rim = COLOR.g;
	lit = COLOR.b / 0.8;
	px = UV;
	float k = along(UV);
	up = risen(k);
	float high = HIGH * mix(LOW, 1.0, k) * up;
	dim = dusk(UV);
	float at_from = along(from);
	spot = from + vec2(0.0, HIGH * mix(LOW, 1.0, at_from) * risen(at_from));
	glow = lamps(UV);
	dirt = vec3(0.0);
	vec2 at = VERTEX - wobble(UV);
	float after = t - FALL_AT - DROP;
	if (kind > 0.5) {
		at.y -= high;
	}
	if (kind == 1.0) {
		dirt = cut_soil(UV);
		wall = min(high, CUSTOM0.z);
		at.y += wall * inner;
		at.x += (mid - at.x) * 0.14 * inner * wall / 70.0;  // 밑으로 갈수록 오므라든다: 접시가 아니라 뜯겨 나온 흙덩이
	} else if (kind == 2.0 && rim < 0.5 && after > 0.0) {
		at.y -= (1.5 + 5.0 * rnd) * (1.0 - smoothstep(0.02, 0.15, torn_at(distance(UV, spot) / reach))) * sin(PI * min(after / (0.08 + 0.07 * rnd), 1.0));  // 부서지며 조각마다 따로 튄다. 크게 벌어진 금 둘레는 그대로: 튀는 틈으로 밑바닥이 밝은 줄로 비쳤다
	}
	if (kind > 4.5) {
		float k = clamp(after / SEEP, 0.0, 1.0);
		float go = 1.0 - pow(1.0 - k, 3.0);
		wall = CUSTOM0.z;
		at = UV + normalize(UV + vec2(0.01)) * 42.0 * go + vec2(inner, wall) * vec2(62.0, 30.0) * (0.8 + 0.4 * rnd) * (0.55 + 0.75 * go) - vec2(0.0, 10.0 * go);
		dim = min(k / 0.08, 1.0) * (1.0 - k);
		at = k > 0.0 && k < 1.0 ? at : vec2(0.0);
	}
	VERTEX = at;
}

// 눌려 꺼진 자리 (q = 그 자리의 반지름 몫): 그 바닥의 흙 그대로, 위쪽 턱은 그늘지고 아래쪽 턱은 빛을 받는다. 부스러기도 같은 바닥 색
vec3 crushed(vec3 c, vec2 off, float d, float grit) {
	float big = 74.0 * (0.72 + 0.62 * texture(noise_tex, normalize(off + vec2(0.01)) * 0.21 + seed).r) * (0.5 + 0.5 * smoothstep(0.0, 0.07, t));
	float q = d / big;
	float y = dot(c, LUMA);
	vec3 inside = mix(soil.rgb, timber.rgb, wood);
	float low = 1.0 - smoothstep(0.62, 1.0, q + 0.5 * (grit - 0.5));
	c = mix(c, inside * (max(y, 0.12) / dot(inside, LUMA)) * 0.66, 0.6 * low);
	float brink = smoothstep(0.45, 0.85, q) * (1.0 - smoothstep(0.9, 1.25, q));
	c *= 1.0 + brink * mix(0.5, 0.42, dim) * dot(off / max(d, 1.0), vec2(0.45, 0.9));
	float clod = texture(noise_tex, px / 74.0 + seed * 9.0).r - texture(noise_tex, (px + vec2(-2.5, -4.0)) / 74.0 + seed * 9.0).r;
	c *= 1.0 + clamp(clod * 3.2, -0.34, 0.3) * (1.0 - smoothstep(0.7, 1.7, q));
	return c;
}

void fragment() {
	vec4 o = vec4(0.0);
	float after = t - FALL_AT - DROP;
	if (up > 0.001 || (after > 0.0 && after < SEEP)) {
		float grit = texture(noise_tex, px / 46.0 + seed * 3.0).r;
		float bite = 0.7 * texture(noise_tex, px / 120.0 - seed).r + 0.3 * grit;
		if (kind < 0.5) {  // 비워진 자리의 그늘
			float a = 0.88 * smoothstep(0.02, 0.4, up) * mix(1.0, smoothstep(0.0, 16.0, inner + 12.0 * (grit - 0.5)), rim);
			o = vec4(pit.rgb * a, a);
		} else if (kind < 1.5) {
			o = soil_face(px, inner, wall, dirt, 1.0, 0.0);  // 밝은 바닥에서도 굵기와 길이가 저마다 다른 붓결 (고른 세로줄은 나무 그루터기로 읽혔다, 메인 12-30)
			o.rgb *= lit * mix(0.58, 1.0, dim);
		} else if (kind > 4.5) {
			vec2 q = vec2(inner, wall);
			float n = 0.65 * texture(noise_tex, q * vec2(0.41, 0.2) + rnd * 7.0).r + 0.35 * texture(noise_tex, q * vec2(1.0, 0.5) - rnd * 3.0).r;
			float a = 0.6 * dim * smoothstep(0.0, 0.3, 1.0 - dot(q, q)) * smoothstep(0.0, 0.5, (1.0 - dot(q, q)) * 0.75 + (n - 0.62) * 1.5);
			vec3 c = min(top_face(px + q * 40.0, glow) * 1.3 + 0.04, vec3(1.0));
			o = vec4(c * a, a);
		} else if (kind > 3.5) {  // 어두운 바닥에서만: 그 바닥의 색을 밝힌 붓결 한 줄, 굵기가 저마다 다르고 군데군데 끊긴다
			float wide = 0.42 * smoothstep(0.3, 0.6, bite);
			float a = 0.85 * dim * rnd * smoothstep(0.3, 0.9, up) * (1.0 - smoothstep(wide * 0.7, wide + 0.12, abs(inner - 0.36))) * smoothstep(0.3, 0.46, bite);
			vec3 c = top_face(px, glow);
			o = vec4((c * 2.4 + 0.12 * mix(soil.rgb, timber.rgb, wood)) * a, a);
		} else if (kind > 2.5) {  // 번지는 그늘: 덩이가 뜬 만큼만, 바깥으로 거칠게 스러진다
			float a = 0.62 * up * pow(1.0 - inner, 1.6) * smoothstep(-0.1, 0.5, 1.0 - inner - 0.5 * bite);
			o = vec4(pit.rgb * a, a);
		} else {
			vec3 c = top_face(px, glow);
			vec2 off = px - spot;
			float d = length(off);
			float torn = torn_at(d / reach);
			if (d < 175.0) {
				c = crushed(c, off, d, grit);
			}
			c *= 1.0 + (1.0 - rim) * 0.34 * torn * (rnd - 0.5);  // 가까운 조각일수록 저마다 기울어 밝기가 다르다
			float gap = mix(2.6, 1.4, clamp(length(px) / reach, 0.0, 1.0)) * (0.5 + bite);  // 바닥에 있던 금이 실려 올라가고
			float open = smoothstep(0.0, 0.025, after) * (1.0 - smoothstep(0.1, SEEP, after));
			float split = open * (1.5 + SPLIT * smoothstep(0.35, 0.8, length(px) / reach)) * (1.0 - rim) * smoothstep(0.32, 0.66, texture(noise_tex, px / 210.0 + seed * 5.0).r) + 2.0 * open * (grit - 0.5);  // 떨어지는 순간 둘레의 금이 붓처럼 고르지 않게 쩍 벌어졌다 아문다
			float torn_px = 12.0 * torn * (1.0 - rim) * (0.3 + 1.2 * smoothstep(0.25, 0.7, texture(noise_tex, px / 170.0 + seed * 7.0).r)) + 2.5 * torn * (grit - 0.5);
			float past = seal > 0.0 ? smoothstep(seal * 0.95, seal * 1.5, max(abs(px.x), abs(px.y))) : 1.0;  // 옥새 둘레에서는 가늘어진다: 굵은 금이 그 네모의 변에서 뚝 잘렸다
			gap += max(split, torn_px) * past;
			float bare = seal > 0.0 ? smoothstep(seal * 0.93, seal * 1.02, max(abs(px.x), abs(px.y))) : 1.0;
			// 벌어진 금은 깊다: 이쪽을 보는 먼 벽에는 흙이 드러나고 밑은 어둡다
			float wall_in = smoothstep(0.15, 0.75, -normalize(vec2(dFdx(inner), dFdy(inner)) + vec2(1e-5)).y) * smoothstep(3.0, 8.0, gap);
			vec3 inside = mix(soil.rgb, timber.rgb, wood);
			vec3 deep = mix(pit.rgb, inside * clamp(dot(c, LUMA) / dot(inside, LUMA), 0.35, 1.0) * 0.8, wall_in * smoothstep(0.35, 1.0, inner / max(gap, 1.0)) * (0.6 + 0.8 * grit));
			c = mix(c, deep, mix(0.8, 0.94, smoothstep(3.0, 8.0, gap)) * (1.0 - rim) * bare * (1.0 - smoothstep(gap - 0.7, gap + 0.9, inner)));
			float rough = 0.5 + 6.0 * smoothstep(0.36, 0.66, bite);  // 붓으로 뜯긴 바깥
			float edge = mix(1.0, smoothstep(rough - 1.0, rough + 1.0, inner), rim);
			c *= mix(1.0, mix(0.5, 1.0, smoothstep(rough, rough + 9.0, inner)), rim);
			float a = edge * smoothstep(0.0, 0.05, up + step(0.0, after)) * (1.0 - smoothstep(0.12, SEEP, after));
			o = vec4(c * a, a);
		}
	}
	COLOR = vec4(o.rgb * (1.0 - sky), o.a);
}
