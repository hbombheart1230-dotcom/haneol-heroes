shader_type canvas_item;
render_mode blend_premul_alpha;
// 뇌진격 몰아치기의 치솟는 바위 (RisingRockFx, 32): 바위 그림이 땅속에서 밀려 올라오고 (땅 아래는 안 그린다) 서 있다가 다시 가라앉는다.
// VERTEX = 땅에서 잰 px (위 = 음수), UV = 그림 자리, COLOR.r = 늦게 솟는 몫.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float up = 0.0;    // 솟은 몫
uniform float sink = 0.0;  // 가라앉은 몫
uniform float seed = 0.0;
uniform float tall = 130.0;
uniform vec4 pit : source_color = vec4(0.075, 0.045, 0.028, 1.0);

varying vec2 at;
varying float late;

void vertex() {
	late = COLOR.r;
	float own = clamp((up - late * 0.6) / (1.0 - late * 0.6), 0.0, 1.1);
	VERTEX.y += tall * (1.0 - own + 0.55 * sink * sink);
	at = VERTEX;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float n = texture(noise_tex, at / 90.0 + seed).r;
	float ground = (texture(noise_tex, vec2(at.x / 60.0 + seed, 0.3)).r - 0.5) * 18.0;  // 땅에 묻힌 아랫단이 들쭉날쭉
	float above = -at.y - ground;
	vec3 stone = mix(vec3(dot(t.rgb, vec3(0.3, 0.55, 0.15))), t.rgb, 0.35) * vec3(1.24, 1.1, 0.9);  // 그림의 보랏빛 그늘을 흙빛으로 (보라는 사임당 것)
	vec3 c = mix(pit.rgb, stone, smoothstep(-4.0, 24.0, above));  // 밑동은 그늘
	float a = t.a * smoothstep(-1.0, 1.5, above) * (1.0 - smoothstep(0.45, 1.0, sink + (n - 0.5) * 0.3));
	COLOR = vec4(c * a, a);
}
