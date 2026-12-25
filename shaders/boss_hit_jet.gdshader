shader_type canvas_item;
render_mode blend_premul_alpha;
// 대장 기술이 맞는 순간 솟는 줄기 (BossHitFx, 30). 줄기 하나 = 던져진 물·진흙·눈이 지나온 길 (머리는 지금 자리, 꼬리는 trail초 전 자리):
// 솟을 때 길고, 떨어지면 꼬리가 따라붙어 짧아지다 없어진다. 그물 = BossHitMesh.jets, 단위 = 판정 반지름.
// INSTANCE_CUSTOM (GwStormLayer): x = 태어난 때, y = 벌, z = 안 씀, w = 수명 초.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float now = 0.0;
uniform float cool = 0.35;  // 봉우리가 꺼진 뒤 어두워지는 몫
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.9, 0.9, 0.9, 1.0);
uniform vec4 body : source_color = vec4(0.6, 0.6, 0.6, 1.0);
uniform vec4 deep : source_color = vec4(0.3, 0.3, 0.3, 1.0);
uniform vec4 ink : source_color = vec4(0.08, 0.08, 0.08, 1.0);
uniform float rise = 0.8;
uniform float fly = 0.42;
uniform float trail = 0.14;
uniform float thick = 0.1;
uniform float from = 0.1;
uniform float squash = 0.8;
uniform float reach = 1.0;
uniform float sticky = 0.0;

varying flat float age;
varying flat float life;
varying flat vec4 jet;
varying float side;
varying float s;
varying float lit;

float sm(float a, float b, float x) {
	float t = clamp((x - a) / (abs(b - a) < 0.00001 ? 0.00001 : b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

// tau초에 있는 자리.
vec2 at_time(float tau, vec4 c) {
	float u = clamp(tau / (fly * (0.65 + 0.55 * c.b)), 0.0, 1.0);
	float d = mix(from, max((0.45 + 0.52 * c.g) * reach, from + 0.12), u);
	float h = rise * (0.3 + 0.7 * c.b) * 4.0 * u * (1.0 - u);
	return vec2(cos(c.r * TAU), sin(c.r * TAU) * squash) * d - vec2(0.0, h);
}

void vertex() {
	age = mod(now - INSTANCE_CUSTOM.x + 8.0, 4.0);
	life = INSTANCE_CUSTOM.w;
	float set = floor((UV.x + 2.0) / 4.0);
	side = UV.x - set * 4.0;
	s = UV.y;
	jet = COLOR;
	float drop = step(COLOR.a, 0.3);
	float back = trail * mix(1.0, 0.4, drop) * (1.0 + sticky * 0.7);
	float tau = max(age - back * (1.0 - s), 0.0);
	vec2 p = at_time(tau, COLOR);
	vec2 v = at_time(tau + 0.012, COLOR) - at_time(max(tau - 0.012, 0.0), COLOR);
	vec2 n = length(v) > 0.0001 ? normalize(vec2(-v.y, v.x)) : vec2(0.0);  // 다 떨어진 마디는 굵기도 없다
	float shape = mix(pow(s, 0.7) * sqrt(max(1.0 - pow(s, 5.0), 0.0)), mix(0.35, 1.0, pow(s, 4.0)) * sqrt(max(1.0 - pow(s, 9.0), 0.0)) * sm(0.0, 0.1, s), sticky);
	float w = thick * COLOR.a * shape * (1.0 - 0.45 * age / max(life, 0.01));
	lit = dot(n * side, vec2(-0.35, -0.94));
	VERTEX = abs(set - INSTANCE_CUSTOM.y) < 0.5 && age < life ? p + n * side * w : vec2(0.0);
}

void fragment() {
	float k = age / max(life, 0.01);
	float seed = jet.r * 7.3;
	float grain = texture(noise_tex, vec2(s * 0.55 - age * 0.9 + seed, side * 0.16 + seed)).r;
	float hair = texture(noise_tex, vec2(s * 0.22 - age * 0.5 + seed, side * 0.62 + seed * 1.7)).r;
	float tear = mix((1.0 - s) * 0.55 + k * 0.7, k * 0.25, sticky);  // 꼬리부터 부서진다
	float edge = 1.0 - abs(side);
	float aa = fwidth(edge) + 0.02;
	float cut = edge - max(grain - 0.36, 0.0) * tear * 2.2 - max(hair - 0.5, 0.0) * tear * 1.4;
	float cover = sm(0.0, aa + 0.05, cut);
	vec3 c = mix(deep.rgb, body.rgb, sm(-0.7, 0.25, lit + (hair - 0.5) * 0.9));
	c = mix(c, core.rgb, sm(0.05, 0.75, lit + (hair - 0.42) * 1.2));
	c = mix(c, hot.rgb, sm(0.45, 0.75, lit + (grain - 0.5) * 0.7) * sm(0.3, 1.0, s) * mix(1.0, 0.55, k));
	c = mix(ink.rgb, c, sm(0.06, 0.24, cut));  // 가는 먹 테
	float a = cover * (1.0 - sm(0.72, 1.0, k));
	c *= 1.0 - cool * sm(0.085, 0.245, age);
	COLOR = vec4(c * a, a);
}
