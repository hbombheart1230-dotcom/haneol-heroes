shader_type canvas_item;
render_mode blend_premul_alpha;
// 뇌진격 몰아치기의 치솟는 바위 (RisingRockFx, 32): 바위 그림이 땅속에서 밀려 올라오고 (땅 아래는 안 그린다) 서 있다가 다시 가라앉는다.
// VERTEX = 땅에서 잰 px (위 = 음수), UV = 그림 자리, COLOR.r = 늦게 솟는 몫.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float up = 0.0;    // 솟은 몫
uniform float sink = 0.0;  // 가라앉은 몫
uniform float seed = 0.0;
uniform float tall = 130.0;
uniform float stroke = 0.22; // 마른 붓 자국의 세기 (작은 돌은 옅게)
uniform float foot = 24.0;   // 밑동 그늘의 높이 px (작은 돌은 얕게)
uniform vec4 pit : source_color = vec4(0.075, 0.045, 0.028, 1.0);
uniform vec4 soil : source_color = vec4(0.27, 0.19, 0.13, 1.0);
uniform vec4 sand : source_color = vec4(0.56, 0.46, 0.35, 1.0);
uniform vec4 light : source_color = vec4(0.82, 0.74, 0.61, 1.0);

varying vec2 at;
varying float late;

void vertex() {
	late = COLOR.r;
	float own = clamp((up - late * 0.6) / (1.0 - late * 0.6), 0.0, 1.1);
	VERTEX.y += tall * (1.0 - own + 0.55 * sink * sink);
	at = VERTEX;
}

// 붓 그림: 바위 그림의 밝기만 받아 먹 · 흙 · 마른 붓 세 단으로 다시 칠하고, 윤곽은 굵기가 흔들리는 먹 선.
void fragment() {
	float n = texture(noise_tex, at / 90.0 + seed).r;
	float dry = texture(noise_tex, vec2(at.x * 0.8 + at.y * 0.5, at.y * 0.8 - at.x * 0.5) / vec2(16.0, 110.0) + seed).r;  // 바위 결을 따라 비스듬히 쓸린 붓 자국
	vec2 wob = (vec2(n, dry) - 0.5) * 0.012;
	vec4 t = texture(TEXTURE, UV + wob);
	vec2 px = TEXTURE_PIXEL_SIZE * (1.6 + 2.2 * n);
	float inside = min(min(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a), min(texture(TEXTURE, UV - vec2(0.0, px.y)).a, texture(TEXTURE, UV + vec2(0.0, px.y)).a));
	float ground = (texture(noise_tex, vec2(at.x / 60.0 + seed, 0.3)).r - 0.5) * 18.0 * min(foot / 24.0, 1.0);  // 땅에 묻힌 아랫단이 들쭉날쭉
	float above = -at.y - ground;
	float v = dot(t.rgb, vec3(0.3, 0.55, 0.15)) + (dry - 0.5) * stroke;
	vec3 c = mix(pit.rgb, soil.rgb, smoothstep(0.16, 0.22, v));
	c = mix(c, sand.rgb * 0.8, smoothstep(0.32, 0.39, v));
	c = mix(c, light.rgb, smoothstep(0.52, 0.6, v));
	c = mix(pit.rgb, c, smoothstep(0.35, 0.75, inside));  // 먹 윤곽
	c = mix(pit.rgb, c, smoothstep(-4.0, foot, above));  // 밑동은 그늘
	float a = t.a * smoothstep(-1.0, 1.5, above) * (1.0 - smoothstep(0.45, 1.0, sink + (n - 0.5) * 0.3));
	COLOR = vec4(c * a, a);
}
