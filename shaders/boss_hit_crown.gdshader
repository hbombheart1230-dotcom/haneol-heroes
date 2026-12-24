shader_type canvas_item;
render_mode blend_premul_alpha;
// 무거운 것이 떨어져 진흙·물·눈이 밀려 솟는 왕관 (BossHitFx, 30): 맞은 자리에서 막 하나가 둘러 솟아 바깥으로 기울다가, 끝부터 찢기며 무너진다.
// 앞쪽은 빛 받은 바깥 면, 뒤쪽은 그늘진 안쪽 면이라 두께로 읽힌다. 그물 = BossHitMesh.crown: VERTEX = (한 바퀴 각 rad, 밑 0 → 끝 1), 뒤에서 앞 차례.
// INSTANCE_CUSTOM: x = 태어난 때, z = 씨앗 (0~1), w = 수명 초. 단위 = 판정 반지름.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float now = 0.0;
uniform float cool = 0.35;  // 봉우리가 꺼진 뒤 어두워지는 몫
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.9, 0.9, 0.9, 1.0);
uniform vec4 body : source_color = vec4(0.6, 0.6, 0.6, 1.0);
uniform vec4 deep : source_color = vec4(0.3, 0.3, 0.3, 1.0);
uniform vec4 ink : source_color = vec4(0.08, 0.08, 0.08, 1.0);
uniform float rise = 0.5;
uniform float fly = 0.42;
uniform float from = 0.1;
uniform float squash = 0.8;
uniform float reach = 1.0;
uniform float fingers = 9.0;
uniform float crown_to = 0.72;
uniform float crumble = 0.0;
uniform float sticky = 0.0;  // 클수록 끝이 뭉툭하다 (진흙·침)

varying flat float seed;
varying flat float age;
varying flat float u;
varying float turn;
varying float v;
varying float front;

float sm(float a, float b, float x) {
	float t = clamp((x - a) / (abs(b - a) < 0.00001 ? 0.00001 : b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

// 이 각의 끝 높이 (고르지 않은 손가락).
float finger(float a) {
	float x = a / TAU * fingers + 0.42 * sin(a * 2.0 + seed * 9.0) + 0.2 * sin(a * 5.0 + seed * 5.0) + seed;
	float w = abs(fract(x) - 0.5) * 2.0;
	float lobe = fract(abs(sin((mod(floor(x), fingers) + 1.0) * 12.9898 + seed * 78.2)) * 43.7585);
	return (0.42 + 0.58 * pow(1.0 - w, mix(1.6, 0.55, sticky))) * (0.45 + 0.75 * lobe);
}

void vertex() {
	age = mod(now - INSTANCE_CUSTOM.x + 8.0, 4.0);
	seed = INSTANCE_CUSTOM.z;
	u = age / (fly * 1.15);
	float a = VERTEX.x;
	turn = a / TAU;
	v = VERTEX.y;
	front = sin(a);
	float k = clamp(u, 0.0, 1.0);
	float go = 1.0 - (1.0 - k) * (1.0 - k);
	float up = pow(k, 0.8);
	float f = finger(a);
	float h = rise * (0.75 + 0.6 * fract(seed * 7.13)) * 1.15 * 4.0 * up * (1.0 - up) * v * f;
	float base = mix(from, crown_to * reach, go) * (1.0 + 0.13 * sin(a * 2.0 + seed * 17.0) + 0.07 * sin(a * 5.0 + seed * 31.0));
	float out_r = base + (0.08 + 0.3 * go) * (1.0 - 0.65 * max(front, 0.0)) * v * sqrt(f);
	VERTEX = u < 1.0 && age < INSTANCE_CUSTOM.w ? vec2(cos(a) * out_r, sin(a) * out_r * squash - h) : vec2(0.0);
}

void fragment() {
	float g = 1.0 + crumble * 1.6;
	float n = texture(noise_tex, vec2(turn * 2.54 * g + seed, v * 0.35 * g - age * 1.1 + seed)).r;
	float hair = texture(noise_tex, vec2(turn * 6.2 + seed * 2.0, v * 0.1 - age * 0.5)).r;
	float br = max(sm(0.35, 1.0, u), crumble * (0.55 + 0.45 * u));  // 무너지는 몫
	float cut = 1.02 - v * 0.45 - max(n - 0.62 + 0.5 * br, 0.0) * 2.6 * (0.35 + v) - br * 0.35;
	float cover = sm(0.0, 0.12, cut) * sm(0.0, 0.22, v - max(n - 0.4, 0.0) * 0.5 + 0.06);
	float near = sm(-0.25, 0.35, front);
	float lit = v * 0.75 + (hair - 0.5) * 1.1;
	vec3 c = mix(deep.rgb, body.rgb, sm(0.0, 0.5, lit + 0.15 * near));
	c = mix(c, core.rgb, sm(0.42, 0.8, lit) * (0.35 + 0.65 * near));
	c = mix(c, hot.rgb, sm(0.7, 1.0, lit + (n - 0.5) * 0.5) * near * (1.0 - 0.5 * u));
	c = mix(ink.rgb, c, sm(0.03, 0.17, cut));
	float a = cover * (1.0 - sm(0.75, 1.0, u));
	c *= 1.0 - cool * sm(0.085, 0.245, age);
	COLOR = vec4(c * a, a);
}
