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

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x) / 6.28318;
	float t = seconds * flow;
	float n = texture(noise_tex, p * 0.2 + vec2(t * 0.07, -t * 0.05)).r;
	float rays = texture(noise_tex, vec2(ang * 2.0, r * 0.22 - t * 0.3)).r;
	float d = 1.0 - r / mix(0.4, 1.0, level) + (rays - 0.5) * 0.9 + (n - 0.5) * 0.5;
	float a = smoothstep(0.05, 0.5, d);
	vec3 col = mix(ink.rgb, main_color.rgb, smoothstep(0.15, 0.45, d));
	col = mix(col, light_color.rgb, smoothstep(0.6, 1.05, d) * 0.7);
	COLOR = vec4(col, a * strength * level * 0.85);
}
