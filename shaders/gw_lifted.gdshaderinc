// 들린 땅의 공통 그림 (gw_lifted_ground: 금 조각마다 · gw_lifted_slab: 통째): 그 자리 바닥 그대로의 윗면, 드러난 흙 단면, 빛 웅덩이.
uniform sampler2D noise_tex : repeat_enable, filter_linear;
#include "res://shaders/gw_floor.gdshaderinc"
uniform float seed = 0.0;
uniform float reach = 330.0;
uniform float wood = 0.0;  // 그 바닥이 나무 갑판
uniform vec4 soil : source_color = vec4(0.42, 0.28, 0.16, 1.0);
uniform vec4 timber : source_color = vec4(0.46, 0.32, 0.215, 1.0);
uniform vec4 pool[4];      // 바닥에 깔린 빛 웅덩이 (LightPools: 달빛, 화톳불): 가운데 px, 반지름, 세로 배율. 빠지면 조각만 어둡게 뜬다
uniform vec4 pool_color[4];
uniform vec2 hero_at = vec2(0.0);  // 넷째 = 영웅 발밑의 빛: 영웅을 따라간다
uniform vec4 wash = vec4(0.0);  // 구역의 색 덮개 (ZoneWash): 빠지면 밤바다의 조각만 붉게 뜬다
uniform float sky = 0.0;  // 바닥에 드리운 어두운 하늘 (기 모으기, 대장 필살): 빠지면 들린 땅만 환하게 뜬다 (38)
uniform vec4 pit : source_color = vec4(0.075, 0.045, 0.028, 1.0);

const float TUCKED = 7.0;  // 윗면 밑에 가려지는 단면의 윗부분 (px)
const float THIN = 30.0;   // 단면이 이보다 얇으면 가려지는 부분도 얇다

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

// 어두운 바닥인 몫: 들린 면이 바닥에 묻히지 않게 단면을 높이고 붓결을 길고 짧게
float dusk(vec2 p) {
	return 1.0 - smoothstep(0.1, 0.26, dot(mix(ground(p), wash.rgb, wash.a), LUMA));
}

// 바닥에 깔린 빛 (정점마다)
vec3 lamps(vec2 p) {
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		float d = length((p - (i == 3 ? hero_at : pool[i].xy)) / vec2(1.0, max(pool[i].w, 0.01))) / max(pool[i].z, 1.0);
		glow += pool_color[i].rgb * pool_color[i].a * (d < 0.35 ? mix(1.0, 0.55, d / 0.35) : 0.55 * max(1.0 - (d - 0.35) / 0.65, 0.0));
	}
	return glow;
}

// 흙 단면 (inner = 위 0 → 밑 1, wall = 두께 px, brim = 앞턱의 밝은 결)
vec4 soil_face(vec2 px, float inner, float wall, vec3 dirt, float dim, float brim) {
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
	float lip = (1.0 - smoothstep(0.5, 2.0 + 5.0 * smoothstep(0.35, 0.65, clod), deep - TUCKED * min(wall / THIN, 1.0))) * smoothstep(0.3, 0.5, hair);
	c = mix(c, dirt * mix(1.15, 1.6, wood), brim * (1.0 - dim) * lip);  // 뜯긴 앞턱의 밝은 결: 둘레 금의 턱과 같은 흙빛, 붓이 눌린 데만. 어두운 바닥에서는 이빨로 읽혀 뺀다
	float torn = mix(0.55 * clod + 0.45 * hair, 0.15 + 0.6 * ends + 0.12 * thin, dim);
	float a = smoothstep(1.0, 6.0, wall) * (1.0 - smoothstep(0.0, mix(0.12, 0.3, dim), inner - 0.5 - 0.95 * torn + 0.12));
	return vec4(c * a, a);
}

// 그 자리 바닥 그대로 (둘레의 갈라진 땅이 눌려 어두운 만큼만 같이 어둡다)
vec3 top_face(vec2 px, vec3 glow) {
	vec3 c = min(mix(ground(px), wash.rgb, wash.a) + glow, vec3(1.0));
	float dark = 0.05 + 0.13 * (1.0 - length(px) / reach);
	c = c * (1.0 - dark) + vec3(0.34, 0.13, 0.02) * dark * 0.6;
	return c;
}
