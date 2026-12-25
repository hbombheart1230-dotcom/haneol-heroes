shader_type canvas_item;
render_mode blend_premul_alpha;
// 징처럼 둥글게 퍼지는 물결 한 줄 (BossHitFx, 30): 가운데에서 판정 끝까지 달려 나가며 가늘어지고, 쇠가 떨듯 결이 떤다. 붓이 마르듯 군데군데 끊긴다.
// 그물 = BossHitMesh.wave (UV.y = 한 바퀴 몫), 단위 = 판정 반지름.
// INSTANCE_CUSTOM: x = 태어난 때, y = 벌, z = 시작 반지름 (몫), w = 수명 초.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float now = 0.0;
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.9, 0.9, 0.9, 1.0);
uniform vec4 body : source_color = vec4(0.6, 0.6, 0.6, 1.0);
uniform vec4 deep : source_color = vec4(0.3, 0.3, 0.3, 1.0);
uniform vec4 ink : source_color = vec4(0.08, 0.08, 0.08, 1.0);
uniform float thick = 0.05;
uniform float run = 0.34;

varying flat float age;
varying flat float life;
varying flat float seed;
varying float side;
varying float turn;

float sm(float a, float b, float x) {
	float t = clamp((x - a) / (abs(b - a) < 0.00001 ? 0.00001 : b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

void vertex() {
	age = mod(now - INSTANCE_CUSTOM.x + 8.0, 4.0);
	life = INSTANCE_CUSTOM.w;
	float set = floor((UV.x + 2.0) / 4.0);
	side = UV.x - set * 4.0;
	turn = UV.y;
	seed = COLOR.r;
	float go = 1.0 - pow(1.0 - min(age / run, 1.0), 2.0);
	float a = turn * TAU;
	float shake = sin(a * 23.0 + age * 90.0) * 0.007 * (1.0 - go) + sin(a * 5.0 + seed * 9.0 + age * 14.0) * 0.012;
	float w = thick * (1.0 - 0.6 * go) * (0.65 + 0.5 * sin(a * 3.0 + seed * 20.0) * sin(a * 2.0 + seed * 5.0));
	float r = mix(INSTANCE_CUSTOM.z, 1.0 - thick * 0.4, go) + shake + side * w;
	VERTEX = abs(set - INSTANCE_CUSTOM.y) < 0.5 && age < life ? vec2(cos(a), sin(a)) * r : vec2(0.0);
}

void fragment() {
	float k = age / max(life, 0.01);
	float around = turn * 9.0;
	float n = texture(noise_tex, vec2(around * 0.5 + seed, side * 0.12 + age * 0.4)).r;
	float hair = texture(noise_tex, vec2(around * 0.18 + seed, side * 0.55 + seed)).r;
	float gap = texture(noise_tex, vec2(turn * 2.0 + seed * 3.0, seed)).r;  // 크게 끊기는 자리
	float edge = 1.0 - abs(side);
	float cut = edge - max(hair - 0.44, 0.0) * (0.8 + 2.4 * k) - max(n - 0.4, 0.0) * 1.6 * k - max(gap - 0.68 + k * 0.3, 0.0) * 3.0;
	float cover = sm(0.0, fwidth(edge) + 0.06, cut);
	float front = side * 0.5 + 0.5;  // 바깥이 밝은 마루
	vec3 c = mix(mix(ink.rgb, deep.rgb, 0.55), body.rgb, sm(0.22, 0.6, front + (hair - 0.5) * 0.35));  // 안쪽은 짙은 골, 바깥은 번쩍이는 마루
	c = mix(c, core.rgb, sm(0.45, 0.7, front + (hair - 0.5) * 0.6));
	c = mix(c, hot.rgb, sm(0.66, 0.8, front + (n - 0.5) * 0.25) * (1.0 - k * 0.5));
	c *= 0.86 + 0.28 * step(0.5, fract(front * 3.0 + hair * 0.4));  // 두드린 쇠의 결 (물결을 따라 가는 줄)
	c = mix(ink.rgb, c, sm(0.05, 0.22, cut));
	float a = cover * (1.0 - sm(0.55, 1.0, k));
	COLOR = vec4(c * a, a);
}
