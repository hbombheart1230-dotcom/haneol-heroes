shader_type canvas_item;
render_mode blend_premul_alpha;
// 들렸다 내려앉는 땅 (GwLiftedGround · GwLiftPlan, 37): 금으로 갈라진 조각마다 그 자리 바닥 그림 그대로 들썩 들린다. 바깥이 높게 기울고, 밑으로 짙은 흙 단면과 그늘이 보인다.
// UV = 땅에서의 px, COLOR = (들리기 시작하는 때 / LATE, 높이 / TOP, 갈래 (0 그늘 · 0.5 흙 단면 · 1 윗면), 이 점이 들리는 몫),
// CUSTOM0 = (윗면·그늘: 가장자리에서 안쪽으로 px · 단면: 위 0 → 밑 1, 내려앉기 시작하는 때, 밝기, 제멋대로 값).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
#include "res://shaders/gw_floor.gdshaderinc"
uniform float t = 0.0;
uniform float seed = 0.0;
uniform float reach = 330.0;
uniform float wood = 0.0;  // 그 바닥이 나무 갑판
uniform vec4 soil : source_color = vec4(0.42, 0.28, 0.16, 1.0);
uniform vec4 timber : source_color = vec4(0.46, 0.32, 0.215, 1.0);
uniform vec4 pool[4];      // 바닥에 깔린 빛 웅덩이 (LightPools: 달빛, 화톳불): 가운데 px, 반지름, 세로 배율. 빠지면 조각만 어둡게 뜬다
uniform vec4 pool_color[4];
uniform vec2 hero_at = vec2(0.0);  // 넷째 = 영웅 발밑의 빛: 영웅을 따라간다
uniform vec4 wash = vec4(0.0);  // 구역의 색 덮개 (ZoneWash): 빠지면 밤바다의 조각만 붉게 뜬다
uniform vec4 pit : source_color = vec4(0.075, 0.045, 0.028, 1.0);

const float LATE = 1.0;
const float TOP = 120.0;
const float RISE = 0.09;
const float DROP = 0.09;
const float TUCKED = 7.0;  // 윗면 밑에 가려지는 단면의 윗부분 (px)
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

// 바닥에 그려진 금의 흔들림 (gw_quake_plate의 p): 조각이 그 금에서 뜯긴다
vec2 wobble(vec2 p) {
	return (vec2(texture(noise_tex, p / 230.0 + seed).r, texture(noise_tex, p.yx / 210.0 - seed).r) - 0.5) * 9.0;
}

vec3 cut_soil(vec2 p) {
	vec3 c = (ground(p) + ground(p + vec2(27.0, 13.0)) + ground(p + vec2(-21.0, -24.0))) / 3.0;
	float y = dot(c, LUMA);
	vec3 inside = mix(soil.rgb, timber.rgb, wood);
	c = mix(c, inside * (y / dot(inside, LUMA)), mix(0.5, 0.92, wood));  // 드러난 속은 물들지 않은 흙빛
	return c * max(1.0, mix(0.2, 0.3, wood) / max(y, 0.02));  // 밤 무대에서도 단면이 읽히게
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
	dim = 1.0 - smoothstep(0.1, 0.26, dot(mix(ground(UV), wash.rgb, wash.a), LUMA));
	dirt = vec3(0.0);
	glow = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		float d = length((UV - (i == 3 ? hero_at : pool[i].xy)) / vec2(1.0, max(pool[i].w, 0.01))) / max(pool[i].z, 1.0);
		glow += pool_color[i].rgb * pool_color[i].a * (d < 0.35 ? mix(1.0, 0.55, d / 0.35) : 0.55 * max(1.0 - (d - 0.35) / 0.65, 0.0));
	}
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
			float along = px.x + 0.6 * px.y;
			float deep = inner * wall;
			float hair = texture(noise_tex, vec2(along / 52.0, deep / 260.0) + seed * 2.0).r;
			float clod = texture(noise_tex, vec2(along, deep * 1.5) / 105.0 - seed).r;
			// 어두운 바닥: 고른 이빨이 늘어서지 않게, 굵기도 길이도 저마다 다른 세로 붓결 (메인 12-29). 넓은 붓 자국 위에 가는 털이 섞이고, 자국마다 먹이 짙어지는 데와 끝나는 데가 다르다
			float broad = texture(noise_tex, vec2(along / 170.0, deep / 700.0 + 0.3) - seed).r;
			float thin = texture(noise_tex, vec2(along / 67.0 + 0.4 * broad, deep / 520.0) + seed * 3.0).r;
			float stroke = smoothstep(0.3, 0.7, 0.65 * broad + 0.35 * thin);
			float ends = smoothstep(0.32, 0.68, 0.7 * texture(noise_tex, vec2(along / 230.0, 0.71) + seed).r + 0.3 * texture(noise_tex, vec2(along / 71.0, 0.13) - seed).r);
			float body = mix(smoothstep(0.3, 0.7, 0.6 * hair + 0.4 * clod), stroke, dim);
			vec3 c = dirt * mix(0.8, 0.3, smoothstep(mix(0.1, -0.1 + 0.5 * ends, dim), mix(0.95, 0.5 + 0.6 * ends, dim), inner)) * mix(0.55, mix(1.35, 1.2, dim), body);
			float lip = (1.0 - smoothstep(0.5, 2.0 + 5.0 * smoothstep(0.35, 0.65, clod), deep - TUCKED * min(wall / THICK.x, 1.0))) * smoothstep(0.3, 0.5, hair);
			c = mix(c, dirt * mix(1.15, 1.6, wood), 0.85 * (1.0 - dim) * lip);  // 뜯긴 앞턱의 밝은 결: 둘레 금의 턱과 같은 흙빛, 붓이 눌린 데만. 어두운 바닥에서는 이빨로 읽혀 뺀다
			float torn = mix(0.55 * clod + 0.45 * hair, 0.15 + 0.6 * ends + 0.12 * thin, dim);
			float a = smoothstep(1.0, 6.0, wall) * (1.0 - smoothstep(0.0, mix(0.12, 0.3, dim), inner - 0.5 - 0.95 * torn + 0.12));
			o = vec4(c * a, a);
		} else {  // 윗면: 그 자리 바닥 그대로 (둘레의 갈라진 땅이 눌려 어두운 만큼만 같이 어둡다)
			vec3 c = min(mix(ground(px), wash.rgb, wash.a) + glow, vec3(1.0));
			float dark = 0.05 + 0.13 * (1.0 - length(px) / reach);
			c = c * (1.0 - dark) + vec3(0.34, 0.13, 0.02) * dark * 0.6;
			c *= 1.0 + (light + 0.2 * (1.0 - smoothstep(0.12, 0.3, dot(c, LUMA)))) * min(up, 1.0);  // 어두운 바닥에서는 들린 면이 빛을 조금 더 받는다
			float rough = 0.5 + 5.0 * smoothstep(0.42, 0.66, 0.75 * grit + 0.25 * texture(noise_tex, px / 19.0).r);  // 갈필로 뜯긴 가장자리
			float a = smoothstep(rough - 1.5, rough + 1.5, inner);
			c *= mix(0.66, 1.0, smoothstep(rough, rough + 4.0, inner));
			a *= smoothstep(0.0, 0.12, up + step(0.0, after)) * (1.0 - smoothstep(0.03, SEEP, after));
			o = vec4(c * a, a);
		}
	}
	COLOR = o;
}
