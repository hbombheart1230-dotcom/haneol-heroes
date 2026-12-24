shader_type canvas_item;
render_mode blend_premul_alpha;
// 큰 나비가 매화로 터지는 꽃잎 (SaButterflyFx, 28): 꽃잎마다 제 쪽·빠르기로 튀었다가 공기에 막혀 느려지고, 뒤집히며 내려앉는다.
// 그물: 꽃잎마다 네모 하나, UV = 그림 자리, COLOR.r = 방향(한 바퀴 몫), g = 빠르기, b = 크기, a = 뒤집힘.

uniform sampler2D tex : filter_linear_mipmap;
uniform float age = 0.0;
uniform float life = 1.0;
uniform float power = 1.0;
uniform vec4 deep : source_color = vec4(0.36, 0.14, 0.46, 1.0);

varying float shade;
varying float k;

float sm(float a, float b, float x) {
	float q = clamp((x - a) / (abs(b - a) < 0.00001 ? 0.00001 : b - a), 0.0, 1.0);
	return q * q * (3.0 - 2.0 * q);
}

void vertex() {
	k = clamp(age / life, 0.0, 1.0);
	float a = COLOR.r * TAU;
	vec2 dir = vec2(cos(a), sin(a) * 0.72);
	float drag = 5.5;
	float out_px = (220.0 + 1250.0 * COLOR.g) * power * (1.0 - exp(-drag * age)) / drag;
	float sway = sin(age * (5.0 + 4.0 * COLOR.a) + COLOR.a * 20.0) * 9.0 * sm(0.15, 0.6, k);
	float spin = COLOR.a * TAU + age * mix(-9.0, 9.0, COLOR.b);
	float turn = cos(age * (7.0 + 6.0 * COLOR.g) + COLOR.a * 11.0);   // 뒤집히는 두께
	vec2 q = (UV - vec2(0.5)) * vec2(1.0, 0.25 + 0.75 * abs(turn));
	q = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * q;
	float size = (20.0 + 24.0 * COLOR.b) * power * sm(0.0, 0.05, age) * (1.0 - 0.35 * k);
	shade = turn * 0.5 + 0.5;
	VERTEX = q * size + dir * out_px + vec2(sway, -46.0 * sm(0.0, 0.25, k) + 95.0 * k * k);
}

void fragment() {
	vec4 t = texture(tex, UV);
	vec3 col = mix(t.rgb * 1.12, deep.rgb, (1.0 - shade) * 0.45);
	col = mix(col, vec3(1.0, 0.9, 0.97), exp(-age * 16.0) * 0.6);   // 터지는 순간 밝다
	float a = t.a * sm(1.0, 0.7, k);
	COLOR = vec4(col * a, a);
}
