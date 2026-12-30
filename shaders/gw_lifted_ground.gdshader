shader_type canvas_item;
render_mode blend_premul_alpha;
// 들렸다 내려앉는 땅 (GwLiftedGround · GwLiftPlan, 37): 금으로 갈라진 조각마다 그 자리 바닥 그림 그대로 들썩 들린다. 바깥이 높게 기울고, 밑으로 짙은 흙 단면과 그늘이 보인다.
// UV = 땅에서의 px, COLOR = (들리기 시작하는 때 / LATE, 높이 / TOP, 갈래 (0 그늘 · 0.5 흙 단면 · 1 윗면), 이 점이 들리는 몫),
// CUSTOM0 = (윗면·그늘: 가장자리에서 안쪽으로 px · 단면: 위 0 → 밑 1, 내려앉기 시작하는 때, 밝기, 제멋대로 값).

uniform float t = 0.0;
#include "res://shaders/gw_lifted.gdshaderinc"
const float LATE = 1.0;
const float TOP = 120.0;
const float RISE = 0.09;
const float DROP = 0.09;
const float SEEP = 0.14;  // 앉은 뒤 제 바닥으로 스며드는 시간
const vec2 THICK = vec2(30.0, 42.0);  // 흙 단면의 두께 (px, 밝은 바닥 · 어두운 바닥). 그 밑은 그늘

varying flat float kind;
varying flat float rnd;
varying flat float light;
varying flat vec3 dirt;
varying float inner;
varying vec2 px;
varying vec3 glow;
varying float up;     // 들린 몫
varying float wall;   // 단면의 높이 (px)
varying float dim;    // 어두운 바닥인 몫: 들린 면이 바닥에 묻히지 않게 단면을 높이고 붓결을 길고 짧게
varying float after;  // 내려앉은 뒤 흐른 시간

// 확 들려 (맞는 순간 가장 높다) 천천히 가라앉으며 버티다가 (멎어 있지 않는다), 털썩 떨어져 한 번 작게 튄다.
float risen(float a, float fall) {
	if (a <= 0.0) {
		return 0.0;
	}
	float k = min(a / RISE, 1.0);
	float h = (1.0 - pow(1.0 - k, 3.0)) * (1.0 - 0.18 * smoothstep(RISE, RISE + 0.16, a) - 0.14 * clamp((a - RISE - 0.16) / 0.5, 0.0, 1.0));
	float d = clamp(fall / DROP, 0.0, 1.0);
	float hop = fall > DROP ? 0.09 * sin(PI * min((fall - DROP) / 0.09, 1.0)) : 0.0;
	return h * (1.0 - d * d) + hop;
}

void vertex() {
	kind = floor(COLOR.b * 2.0 + 0.5);
	rnd = CUSTOM0.w;
	light = CUSTOM0.z;
	inner = CUSTOM0.x;
	px = UV;
	float fall = t - CUSTOM0.y;
	after = fall - DROP;
	up = risen(t - COLOR.r * LATE, fall);
	float high = COLOR.g * TOP * COLOR.a * up;
	dim = dusk(UV);
	dirt = vec3(0.0);
	glow = lamps(UV);
	vec2 at = VERTEX - wobble(UV);
	if (kind == 1.0) {
		dirt = cut_soil(UV);
		wall = min(high, mix(THICK.x, THICK.y, dim));
		high -= wall * inner;
	}
	if (kind > 0.5) {
		at.y -= high;
	}
	VERTEX = at;
}

void fragment() {
	vec4 o = vec4(0.0);
	if (up > 0.001 || (after > 0.0 && after < SEEP)) {
		float grit = texture(noise_tex, px / 46.0 + rnd * 3.0).r;
		if (kind < 0.5) {  // 비워진 자리와 옆 땅에 지는 그늘
			float a = 0.9 * smoothstep(0.05, 0.6, up) * smoothstep(0.0, 13.0, inner + 9.0 * (grit - 0.5));
			o = vec4(pit.rgb * a, a);
		} else if (kind < 1.5) {  // 흙 단면: 위는 그 바닥의 흙, 아래로 갈수록 짙다. 붓결이 세로로 서고 밑은 뜯긴다
			o = soil_face(px, inner, wall, dirt, dim, 0.85);
		} else {  // 윗면: 그 자리 바닥 그대로 (둘레의 갈라진 땅이 눌려 어두운 만큼만 같이 어둡다)
			vec3 c = top_face(px, glow);
			c *= 1.0 + (light + 0.2 * (1.0 - smoothstep(0.12, 0.3, dot(c, LUMA)))) * min(up, 1.0);  // 어두운 바닥에서는 들린 면이 빛을 조금 더 받는다
			float rough = 0.5 + 5.0 * smoothstep(0.42, 0.66, 0.75 * grit + 0.25 * texture(noise_tex, px / 19.0).r);  // 갈필로 뜯긴 가장자리
			float a = smoothstep(rough - 1.5, rough + 1.5, inner);
			c *= mix(0.66, 1.0, smoothstep(rough, rough + 4.0, inner));
			a *= smoothstep(0.0, 0.12, up + step(0.0, after)) * (1.0 - smoothstep(0.03, SEEP, after));
			o = vec4(c * a, a);
		}
	}
	COLOR = vec4(o.rgb * (1.0 - sky), o.a);
}
