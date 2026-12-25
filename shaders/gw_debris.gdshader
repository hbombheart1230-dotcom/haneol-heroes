shader_type canvas_item;
render_mode blend_premul_alpha;
// 광개토 낙뢰의 튀는 것 (GwStorm, 27): 불꽃 줄기와 흙덩이·돌. 그물에 저마다의 방향·빠르기를 담아 두고 나이로 날린다 (던진 물체 셈).
// 불꽃: UV.x = 옆 + 4 × 벌, UV.y = 꼬리 0 → 머리 1. 돌: UV.x = 밝기 (0 = 먹 테) + 4 × 벌, UV.y = 크기 px, VERTEX = 돌 모양 (크기 1).
// COLOR: r = 방향 (한 바퀴 몫), g = 빠르기, b = 위로 솟는 힘 (불꽃은 굵기), a = 돎.
// INSTANCE_CUSTOM: x = 태어난 때, y = 벌, z = 세기 배율, w = 수명 초.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float now = 0.0;
uniform bool stones = false;
uniform float core = 0.0;
uniform float glint = 1.0;  // 막 튀어나온 돌이 받는 벼락 빛 (땅만 울리는 돌은 0)
uniform vec4 gold : source_color = vec4(1.0, 0.93, 0.3, 1.0);
uniform vec4 deep : source_color = vec4(1.0, 0.78, 0.14, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.99, 0.9, 1.0);
uniform vec4 ink : source_color = vec4(0.05, 0.035, 0.025, 1.0);
uniform vec4 soil : source_color = vec4(0.5, 0.33, 0.17, 1.0);
uniform vec4 soil_light : source_color = vec4(1.0, 0.78, 0.42, 1.0);
uniform float gravity = 1500.0;

// 거꾸로 된 끝(a > b)도 되는 smoothstep: 엔진 것은 그때 값을 약속하지 않는다 (폰마다 다를 수 있음).
float sm(float a, float b, float x) {
	float t = clamp((x - a) / (abs(b - a) < 0.00001 ? 0.00001 : b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

varying flat float age;
varying flat float life;
varying vec2 at;
varying float shade;

void vertex() {
	age = mod(now - INSTANCE_CUSTOM.x + 8.0, 4.0);
	life = INSTANCE_CUSTOM.w;
	float power = INSTANCE_CUSTOM.z;
	vec2 dir = vec2(cos(COLOR.r * TAU), sin(COLOR.r * TAU));
	if (stones) {
		float vz = (260.0 + 620.0 * COLOR.b) * sqrt(power);
		float land = 2.0 * vz / gravity;
		float t = min(age, land);
		float slide = age > land ? 1.0 - exp(-(age - land) * 9.0) : 0.0;
		vec2 ground = dir * (40.0 + 300.0 * COLOR.g) * power * (t + slide * 0.06);
		float a = (COLOR.a - 0.5) * 26.0 * t;
		mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		vec2 p = turn * VERTEX * UV.y;
		float set = floor((UV.x + 2.0) / 4.0);
		shade = UV.x - set * 4.0;
		at = VERTEX;
		VERTEX = abs(set - INSTANCE_CUSTOM.y) < 0.5 && age < life ? p + ground * vec2(1.0, 0.62) - vec2(0.0, vz * t - 0.5 * gravity * t * t) : vec2(0.0);
	} else {
		float set = floor((UV.x + 2.0) / 4.0);
		float side = UV.x - set * 4.0;
		float sp = (220.0 + 620.0 * COLOR.g) * power;
		float drag = 7.0;
		vec2 p = dir * sp * (1.0 - exp(-drag * age)) / drag + vec2(0.0, 420.0 * age * age);
		vec2 v = dir * sp * exp(-drag * age) + vec2(0.0, 840.0 * age);
		vec2 o = normalize(v);
		float len = clamp(length(v) * 0.05, 5.0, 46.0) * power;
		float w = (1.6 + 2.6 * COLOR.b) * power * (1.0 - age / max(life, 0.01) * 0.6);
		at = vec2(side, UV.y);
		shade = 1.0;
		VERTEX = abs(set - INSTANCE_CUSTOM.y) < 0.5 && age < life ? p - o * len * (1.0 - UV.y) + vec2(-o.y, o.x) * side * w * (0.15 + 0.85 * UV.y) : vec2(0.0);
	}
}

void fragment() {
	float k = age / max(life, 0.01);
	if (stones) {
		float n = texture(noise_tex, at * 0.23 + 0.4).r;
		vec3 c = shade < 0.05 ? ink.rgb : mix(soil.rgb * 0.7, soil_light.rgb, clamp(shade + (n - 0.5) * 0.5, 0.0, 1.0));
		c += deep.rgb * (1.0 - sm(0.05, 0.45, age)) * step(0.05, shade) * 0.55 * glint;  // 막 튀어나온 돌은 벼락 빛을 받는다
		float a = 1.0 - sm(0.72, 1.0, k);
		COLOR = vec4(c * a, a);
	} else {
		float a = (1.0 - k * k) * sm(0.0, 0.25, at.y);
		vec3 c = mix(deep.rgb, gold.rgb, at.y);
		c = mix(c, hot.rgb, sm(0.7, 1.0, at.y) * mix(0.5, 1.0, core) * (1.0 - k));
		COLOR = vec4(c * a, a * 0.75);
	}
}
