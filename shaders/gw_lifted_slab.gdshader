shader_type canvas_item;
render_mode blend_premul_alpha;
// 통째로 들리는 땅덩이 (GwLiftSlab, 짝패 무너지는 땅, 37): 갈라진 땅이 한 덩이로 번쩍 들렸다가 쾅 떨어지며 조각마다 튀고, 금만 남는다.
// 윗면은 그 자리 바닥 그대로 (금도 그대로 실려 올라간다), 밑으로 두꺼운 흙, 비워진 자리에는 짙은 그늘.
// UV = 땅에서의 px, COLOR = (조각의 제멋대로 값, 덩이의 바깥 변이면 1, 흙 단면이 빛 받는 몫), CUSTOM0 = (변에서 안쪽으로 px · 단면: 위 0 → 밑 1, 갈래 (0 비워진 자리 · 1 흙 단면 · 2 윗면 · 3 둘레에 번지는 그늘), 단면의 두께 px).

uniform float t = 0.0;
#include "res://shaders/gw_lifted.gdshaderinc"
uniform vec2 from = vec2(0.0);  // 친 자리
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
		at.y -= (2.0 + 7.0 * rnd) * sin(PI * min(after / (0.08 + 0.07 * rnd), 1.0));  // 부서지며 조각마다 따로 튄다
	}
	VERTEX = at;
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
		} else if (kind > 2.5) {  // 번지는 그늘: 덩이가 뜬 만큼만, 바깥으로 거칠게 스러진다
			float a = 0.62 * up * pow(1.0 - inner, 1.6) * smoothstep(-0.1, 0.5, 1.0 - inner - 0.5 * bite);
			o = vec4(pit.rgb * a, a);
		} else {
			vec3 c = top_face(px, glow);
			float gap = mix(2.6, 1.4, clamp(length(px) / reach, 0.0, 1.0)) * (0.5 + bite);  // 바닥에 있던 금이 실려 올라가고
			float open = smoothstep(0.0, 0.025, after) * (1.0 - smoothstep(0.1, SEEP, after));
			gap += open * (1.5 + SPLIT * smoothstep(0.35, 0.8, length(px) / reach)) * (1.0 - rim) * smoothstep(0.32, 0.66, texture(noise_tex, px / 210.0 + seed * 5.0).r) + 2.0 * open * (grit - 0.5);  // 떨어지는 순간 둘레의 금이 붓처럼 고르지 않게 쩍 벌어졌다 아문다
			float bare = seal > 0.0 ? smoothstep(seal * 0.93, seal * 1.02, max(abs(px.x), abs(px.y))) : 1.0;
			c = mix(c, pit.rgb, 0.8 * (1.0 - rim) * bare * (1.0 - smoothstep(gap - 0.7, gap + 0.9, inner)));
			float rough = 0.5 + 6.0 * smoothstep(0.36, 0.66, bite);  // 붓으로 뜯긴 바깥
			float edge = mix(1.0, smoothstep(rough - 1.0, rough + 1.0, inner), rim);
			c *= mix(1.0, mix(0.5, 1.0, smoothstep(rough, rough + 9.0, inner)), rim);
			float a = edge * smoothstep(0.0, 0.05, up + step(0.0, after)) * (1.0 - smoothstep(0.12, SEEP, after));
			o = vec4(c * a, a);
		}
	}
	COLOR = o;
}
