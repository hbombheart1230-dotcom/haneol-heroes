shader_type canvas_item;
// 세 갈래 금에서 솟는 얼음 창 (IceRift, 33 이만주 필살): 금이 기고, 창이 솟고, 깨져 가라앉는 것을 남은 시간(due)으로 셈한다. 그림 파일 없음.
// 꼭짓점 x = 가로 -1..1 + 4 × 부분 (0 바닥의 금 · 1 얼음 창 · 2 튀는 조각), y = 길이 0..1.
// INSTANCE_CUSTOM = (늦음 초 — 금은 어디쯤 0..1, 키 px (0 = 금), 기울기 rad, 씨) · COLOR = (1, 금 쪽 바퀴, 금 길이 ÷ 400, 조각 몫/금 굵기).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.82, 0.94, 0.96, 1.0);
uniform vec4 body : source_color = vec4(0.50, 0.80, 0.90, 1.0);
uniform vec4 deep : source_color = vec4(0.22, 0.50, 0.62, 1.0);
uniform vec4 ink : source_color = vec4(0.051, 0.165, 0.22, 1.0);
uniform bool air = false;
uniform vec2 due = vec2(-99.0);
uniform vec2 stay = vec2(0.3, 0.45);
uniform float fade = 0.4;
uniform float creep = 0.62;
uniform float grow = 0.07;

varying flat vec4 k;  // 부분, 씨, 닿은 뒤 초, 삭은 몫
varying vec2 q;
varying flat float slim;  // 키에 견준 가늘기 0..1

void vertex() {
	float part = floor((VERTEX.x + 2.0) / 4.0);
	float v = VERTEX.x - part * 4.0;
	float u = VERTEX.y;
	float px = INSTANCE_CUSTOM.y;
	float s = INSTANCE_CUSTOM.w;
	bool crack = px < 1.0;
	float left = due.y + (crack ? 0.0 : INSTANCE_CUSTOM.x);
	float age = -left;
	float gone = clamp((age - stay.y) / fade, 0.0, 1.0);
	vec2 pos = vec2(0.0);
	bool show = false;
	if (part < 0.5) {
		float reach = clamp((creep - left) / (creep * 0.85), 0.0, 1.0) * 1.05;  // 금 머리가 간 몫
		float mine = clamp((reach - INSTANCE_CUSTOM.x) / 0.15, 0.0, 1.0);
		show = crack && !air && mine > 0.0 && gone < 1.0;
		float ang = COLOR.g * 6.28318;
		vec2 g = vec2(cos(ang), sin(ang));
		vec2 n = vec2(-g.y, g.x);
		float len = COLOR.b * 400.0 * 1.06;
		float open = COLOR.a * (left > 0.0 ? 9.0 : 9.0 + 15.0 * (1.0 - exp(-age * 24.0)) * (1.0 - gone));
		float zig = (fract(sin(floor(u * 4.0 + 0.5) * 12.9 + s * 78.2) * 43758.5) - 0.5) * 26.0 * step(0.1, u) * step(u, 0.9);
		pos = g * len * u * mine + n * (zig + v * open);
	} else if (part < 1.5) {
		show = !crack && !air && left < grow && gone < 1.0;
		float t = clamp((age + grow) / grow, 0.0, 1.0);  // 닿는 때에 다 솟아 있다
		float tall = px * t * (1.0 + 0.16 * sin(clamp(age / 0.12, 0.0, 1.0) * 3.14159)) * (1.0 - gone * gone * 0.8);
		vec2 up = vec2(sin(INSTANCE_CUSTOM.z), -cos(INSTANCE_CUSTOM.z));
		vec2 n = vec2(-up.y, up.x);
		float w = px * mix(0.17, 0.115, clamp(px / 260.0, 0.0, 1.0));
		float prof = u < 0.2 ? mix(0.78, 1.0, u / 0.2) : mix(1.0, 0.0, pow((u - 0.2) / 0.8, 1.25));
		pos = up * tall * u + n * (v * w * prof + w * (s - 0.5) * 1.3 * u * u);
	} else {
		float life = 0.42;
		show = !crack && COLOR.a > 0.05 && age > 0.0 && age < life && (COLOR.a > 0.95) == air;
		gone = age / life;
		vec2 fly = normalize(vec2(sin(INSTANCE_CUSTOM.z) * 1.6 + (s - 0.5) * 1.8, -1.0));
		vec2 n = vec2(-fly.y, fly.x);
		float h = px * 0.42;
		pos = vec2(0.0, -px * 0.25) + fly * h * (1.8 * gone + u) + vec2(0.0, 240.0 * age * age) + n * v * h * 0.55;
	}
	k = vec4(part, s, age, gone);
	q = vec2(v, u);
	slim = clamp(px / 260.0, 0.0, 1.0);
	VERTEX = show ? pos : vec2(0.0);
}

float hair(vec2 p) {
	return clamp((texture(noise_tex, p).r - 0.36) / 0.28, 0.0, 1.0);
}

void fragment() {
	float u = q.y;
	float v = q.x;
	float side = abs(v);
	float s = k.y;
	float gone = k.w;
	vec3 o = body.rgb;
	float a;
	if (k.x < 0.5) {  // 금: 먹빛 골, 한쪽 밝은 얼음 날
		float rough = hair(vec2(v * 0.12 + s * 5.0, u * 0.30 + s * 2.0));
		float lim = 1.0 - 0.55 * rough;
		a = 1.0 - smoothstep(lim - 0.18, lim, side);
		o = mix(ink.rgb, deep.rgb, 0.35 * rough);
		o = mix(o, core.rgb, smoothstep(0.30, 0.48, -v) * (0.6 + 0.4 * rough));
		o = mix(o, hot.rgb, 0.8 * exp(-max(k.z, 0.0) * 9.0) * step(0.0, k.z));
		a *= smoothstep(gone * 1.2 - 0.2, gone * 1.2, rough * 0.6 + 0.4);
	} else if (k.x < 1.5) {
		float bristle = hair(vec2(v * 0.42 + s * 7.3, u * 0.10 + s * 3.1));
		float fine = hair(vec2(v * 0.95 + s * 5.7, u * 0.20 - s * 2.3));
		float grain = bristle * 0.55 + fine * 0.45;
		float lim = 1.0 - 0.34 * bristle * (0.4 + 0.6 * u);
		a = 1.0 - smoothstep(lim - 0.09, lim, side);
		float dry = 0.40 * smoothstep(0.45, 1.0, u) + 0.40 * smoothstep(0.45, 1.0, side) + 0.5 * (1.0 - smoothstep(0.0, 0.14, u));
		a *= smoothstep(dry - 0.07, dry + 0.07, grain + 0.12);
		float ridge = (s - 0.5) * 0.7 * (1.0 - u) - 0.1;                       // 모서리: 왼 면은 밝고 오른 면은 짙다
		float face = smoothstep(ridge - 0.05, ridge + 0.05, v);
		o = mix(mix(body.rgb, core.rgb, 0.35 + 0.65 * grain), mix(deep.rgb, body.rgb, 0.45 * grain + 0.25 * u), face);
		o = mix(o, hot.rgb, (1.0 - smoothstep(0.03, 0.12, abs(v - ridge))) * (0.55 + 0.45 * fine));
		o = mix(o, hot.rgb, 0.55 * smoothstep(0.65, 1.0, u));
		o = mix(o, ink.rgb, smoothstep(lim - 0.24, lim - 0.08, side) * (v > 0.0 ? 0.95 : 0.4));
		o = mix(o, hot.rgb, 0.8 * exp(-max(k.z, 0.0) * 13.0));
		a *= smoothstep(gone * 1.25 - 0.2, gone * 1.25, grain * 0.55 + 0.45 - 0.3 * u);
	} else {  // 튀는 얼음 조각: 모난 부스러기 여럿
		vec2 g = vec2(v * 1.7 + 1.7, u * 3.0);
		vec2 c = floor(g);
		vec2 f = fract(g) - 0.5;
		float r = fract(sin(dot(c, vec2(12.9898, 78.233)) + s * 91.7) * 43758.5);
		float ca = cos(r * 6.28 + k.z * 9.0);
		float sa = sin(r * 6.28 + k.z * 9.0);
		f = vec2(f.x * ca - f.y * sa, f.x * sa + f.y * ca);
		float chip = max(abs(f.x) * 1.9 + f.y * 0.7, -f.y * 1.3 + abs(f.x) * 0.4);
		float big = (0.10 + 0.24 * r) * (1.0 - gone * 0.8);
		a = step(0.25, r) * (1.0 - smoothstep(big - 0.04, big, chip));
		o = mix(deep.rgb, hot.rgb, step(f.x, 0.0) * 0.7 + 0.25);
	}
	COLOR = vec4(o, a);
}
