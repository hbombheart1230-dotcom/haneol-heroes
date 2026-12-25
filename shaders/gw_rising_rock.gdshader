shader_type canvas_item;
render_mode blend_premul_alpha;
// 뇌진격 몰아치기의 치솟는 바위 (RisingRockFx, 32): 땅속에서 밀려 올라오고 (땅 아래는 안 그린다) 서 있다가 다시 가라앉는다.
// UV = 땅에서 잰 px (위 = 음수), COLOR.r = 면의 밝기 (0 = 먹 테), g = 늦게 솟는 몫. 흙빛은 gw_quake_plate와 같다.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float up = 0.0;    // 솟은 몫
uniform float sink = 0.0;  // 가라앉은 몫
uniform float seed = 0.0;
uniform float tall = 130.0;
uniform vec4 pit : source_color = vec4(0.075, 0.045, 0.028, 1.0);
uniform vec4 soil : source_color = vec4(0.25, 0.14, 0.075, 1.0);
uniform vec4 sand : source_color = vec4(0.72, 0.56, 0.37, 1.0);

varying vec2 rock;
varying float above;

void vertex() {
	float own = clamp((up - COLOR.g * 0.6) / (1.0 - COLOR.g * 0.6), 0.0, 1.1);
	float drop = tall * (1.0 - own + 0.55 * sink * sink);
	rock = UV;
	VERTEX.y += drop;
	above = -VERTEX.y;  // 땅 위 높이
}

void fragment() {
	float n = texture(noise_tex, rock / 90.0 + seed).r;
	float fine = texture(noise_tex, vec2(rock.x / 26.0, rock.y / 70.0) - seed).r;  // 붓이 위아래로 쓸린 결
	float ground = (texture(noise_tex, vec2(rock.x / 60.0 + seed, 0.3)).r - 0.5) * 16.0;  // 땅에 묻힌 아랫단이 들쭉날쭉
	float shade = COLOR.r;
	vec3 c = shade < 0.02 ? pit.rgb : mix(soil.rgb * 0.75, sand.rgb, clamp(shade + (n - 0.5) * 0.35 + (fine - 0.5) * 0.45, 0.0, 1.0));
	c = mix(pit.rgb, c, smoothstep(-6.0, 26.0, above - ground));  // 밑동은 그늘
	float a = smoothstep(-1.0, 1.5, above - ground) * (1.0 - smoothstep(0.45, 1.0, sink + (n - 0.5) * 0.3));
	COLOR = vec4(c * a, a);
}
