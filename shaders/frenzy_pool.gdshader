shader_type canvas_item;
// 광폭 기운 '바닥' (FrenzyAuraFx): 발밑에 고인 원소빛 웅덩이. 가장자리는 마른 붓처럼 갈라지고 안쪽이 천천히 돈다. 고른 고리가 되지 않게 잡음으로 흩는다.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 ink : source_color;
uniform vec4 main_color : source_color;
uniform vec4 light_color : source_color;
uniform float strength = 0.9;
uniform float sparks = 0.0;
uniform float flow = 0.7;
uniform float lean = 0.0;
uniform float streak = 1.6;
uniform float seconds = 0.0;
uniform float level = 1.0;
uniform float shell = 0.0;
uniform float burst = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float t = seconds * flow;
	float n = texture(noise_tex, p * vec2(0.35, 0.35) + vec2(t * 0.07, -t * 0.05)).r;
	float q = texture(noise_tex, p * vec2(0.9, 0.5) + vec2(-t * 0.1, t * 0.08)).r;
	float d = 1.0 - length(p) / mix(0.4, 1.0, level) + (n - 0.5) * 0.9 + (q - 0.5) * 0.7;
	float a = smoothstep(0.0, 0.75, d) * 0.6 * smoothstep(0.3, 0.6, n * 0.7 + q * 0.3 + 0.12) * smoothstep(1.0, 0.8, length(p));
	vec3 col = mix(main_color.rgb, light_color.rgb, smoothstep(0.6, 1.1, d) * 0.6);
	COLOR = vec4(col, a * strength * level);
}
