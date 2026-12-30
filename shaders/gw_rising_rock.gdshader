shader_type canvas_item;
render_mode blend_premul_alpha;
// 솟는 바위 (RisingRockSlab · RisingRockMesh, 33): 꺾인 면이 밝기로 갈리고 먹금이 끊기는 쐐기들. 36의 그림 그대로.
// COLOR = (솟는 때, 높이 / TOP, 1, 들리는 몫), UV = 땅에서의 px, CUSTOM0 = (획의 가로, 밝기).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
#include "res://shaders/gw_floor.gdshaderinc"
uniform float t = 0.0;
uniform float seed = 0.0;
uniform float up_time = 0.08;
uniform float fall_at = 0.42;
uniform float down_time = 0.09;
uniform sampler2D rock_tex : filter_linear;
uniform vec4 lip : source_color = vec4(0.8, 0.74, 0.69, 1.0);  // 돌빛
uniform vec4 ink : source_color = vec4(0.2, 0.165, 0.145, 1.0);  // 뇌진격 금의 먹빛: 밑동이 금과 이어진다
uniform vec4 soil : source_color = vec4(0.66, 0.45, 0.24, 1.0);

const float TOP = 240.0;

varying flat float own;
varying flat float mark;
varying float inner;
varying vec2 px;
varying float rise;
varying float full;  // 다 솟았을 때 들리는 높이 (px)
varying float wall;

float risen(float a) {
	if (a <= 0.0) {
		return 0.0;
	}
	float k = min(a / up_time, 1.0);
	float d = clamp((t - fall_at) / down_time, 0.0, 1.0);
	return (1.0 - pow(1.0 - k, 3.0)) * (1.0 - d * d);
}

// 솟는 바위 (RisingRockMesh, 33): 꺾인 면마다 밝기(mark)가 갈리고, 결은 구덩이 벽의 먹결을 면마다 다른 쪽으로 옅게 (세로 결은 통나무로 읽혔다).
// mark 1.5 이상 = 깨진 변의 밝은 테, 0 아래 = 획의 먹금 (inner = 획의 가로).
vec4 shard(float n, vec3 here) {
	vec2 p = vec2(px.x, px.y - full);
	float turn = mark * 5.0;
	p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	vec2 at = abs(fract(p / vec2(328.0, 286.0) + vec2(seed, seed * 3.0)) * 2.0 - 1.0);
	float v = dot(texture(rock_tex, vec2(0.34, 0.33) + vec2(0.32, 0.28) * at).rgb, LUMA);
	float cut = smoothstep(0.03, 0.22, v + 0.12 * (n - 0.5));
	vec3 c = mix(ink.rgb, lip.rgb * 0.86, 0.35 + 0.65 * cut) * mark;
	// 갈필: 면마다 다른 쪽으로 길게 쓸린 마른 붓 자국 (먹이 스친 줄, 붓이 비껴간 밝은 줄). 매끈한 면은 도형으로 읽혔다 (메인 12-27)
	float hair = texture(noise_tex, vec2(p.x / 210.0, p.y / 15.0) + seed).r;
	float load = texture(noise_tex, p / 70.0 - seed).r;
	c = mix(c, ink.rgb * 0.9, 0.7 * smoothstep(0.52, 0.66, hair + 0.35 * (load - 0.5)));
	c = mix(c, lip.rgb * max(mark, 0.6) * 1.08, 0.5 * smoothstep(0.5, 0.38, hair) * smoothstep(0.4, 0.6, load));
	float up = full * rise;
	float a = smoothstep(0.0, 0.3, rise);
	float grit = texture(noise_tex, vec2(px.x, up) / 26.0 + seed).r;
	if (mark > 1.5 || mark < 0.0) {  // 획: 가로 가장자리가 해지고 먹이 떨어진 데서 끊긴다
		c = mark > 1.5 ? lip.rgb * 1.2 : ink.rgb * 0.75;
		a *= smoothstep(0.0, 0.18, (mark > 1.5 ? 0.62 : 0.8) - abs(inner) * 0.6 - smoothstep(0.42, 0.68, grit) * 0.75);
	}
	// 밑동: 그 자리 바닥의 흙가루가 돌에 묻어 올라오고, 알갱이로 흩어지며 땅에 잠긴다
	float buried = min(46.0, wall * 0.34);
	vec3 earth = mix(soil.rgb * 0.55, here, 0.55) * (0.6 + 0.6 * load);
	c = mix(c, earth, smoothstep(0.35, 0.6, 1.0 - up / buried + 0.5 * (grit - 0.5)));
	a *= smoothstep(0.0, 0.16, up / buried * 1.5 - 0.1 - smoothstep(0.3, 0.72, grit));
	return vec4(c * a, a);
}

void vertex() {
	own = t - COLOR.r;
	mark = CUSTOM0.y;
	inner = CUSTOM0.x;
	px = UV;
	rise = risen(own);
	wall = COLOR.g * TOP * rise;
	full = COLOR.g * TOP * COLOR.a;
	VERTEX.y -= wall * COLOR.a;
}

void fragment() {
	vec4 o = vec4(0.0);
	if (own > 0.0) {
		vec3 here = ground(px);
		o = shard(texture(noise_tex, px / 95.0 + seed).r, here) * (1.0 - smoothstep(0.02, 0.2, max(t - fall_at - down_time, 0.0)));
		// 그 자리 바닥의 어둠을 받는다 (안 받으면 떠 보인다). 치솟는 순간만 깨진 면이 환했다가 식는다 (33)
		float fresh = 1.0 - smoothstep(0.05, 0.2, own);
		o.rgb *= mix(0.85, 1.0, smoothstep(0.04, 0.4, dot(here, LUMA))) * (1.0 + 0.4 * fresh);
		o.rgb += lip.rgb * o.a * 0.05 * fresh;
	}
	COLOR = o;
}
