shader_type canvas_item;
// 언 바닥 (IceSheet, 27 이만주): 내려찍은 자리에서 금이 뻗고 옅은 얼음이 둥글지 않게 번진다. 물(wet_deck)과 달리 흐르지 않고 멈춰 있고, 더 밝고 차갑다.
// UV = 내려찍은 자리에서의 px. 네모 하나, 그리기 한 번, 잡음 읽기 두 번.
#include "res://shaders/flow_common.gdshaderinc"

uniform float t = 0.0;
uniform float hit = 150.0;    // 맞는 반지름
uniform float reach = 340.0;  // 다 번진 반지름
uniform float grow = 0.42;    // 번지는 초
uniform float dry_k = 0.0;    // 녹은 정도

float tile(vec2 p, float gain) {
	return clamp((textureLod(noise_tex, fract(p * 1.8), 0.0).r - 0.5) * gain + 0.5, 0.0, 1.0);
}

float hash(float v) {
	return fract(sin(v * 12.71 + 3.7) * 4375.85);
}

float tri(float v) {
	return abs(fract(v) * 2.0 - 1.0) * 2.0 - 1.0;
}

// 금 한 겹: rays갈래가 from부터 뻗고, 꺾이며 가늘어진다.
float cracks(float r, float a, float rays, float from, float wid, float open, float q) {
	float z = a / 6.2832 * rays + seed * 5.0 + q + (tri(r / 74.0 + q) * 9.0 + tri(r / 31.0 + seed) * 4.0) / max(r, 30.0) / 6.2832 * rays;
	float c = mod(floor(z), rays);
	float dist = abs(fract(z) - 0.5 - (hash(c + q * 31.0 + seed * 9.0) - 0.5) * 0.5) * 6.2832 / rays * r;
	float end = (0.55 + 0.45 * hash(c * 3.1 + q)) * reach * open;
	float th = wid * pow(clamp(1.0 - r / max(end, 1.0), 0.0, 1.0), 0.6);
	return (1.0 - smoothstep(th * 0.5, th + 0.8, dist)) * step(from * (0.7 + 0.6 * hash(c + 5.0)), r) * step(r, end);
}

void fragment() {
	vec2 p = UV;
	float r = length(p);
	float a = atan(p.y, p.x);
	float m = tile(p / 520.0 + seed, 1.6);
	float g = tile(p / 150.0 + seed * 2.0, 1.0);
	float k = 1.0 - clamp(t / grow, 0.0, 1.0);
	float open = 1.0 - k * k * k;
	// 얼음 조각처럼 모난 가장자리
	float rim = 0.5 * tri(a * 11.0 / 6.2832 + seed * 3.0) + 0.32 * tri(a * 23.0 / 6.2832 + seed * 7.0) + 0.18 * tri(a * 47.0 / 6.2832);
	float w = mix(hit * 0.5, reach, open) + rim * 40.0 * open + (m - 0.5) * 44.0 - dry_k * dry_k * 150.0 - r;
	float left_k = 1.0 - smoothstep(0.3, 1.0, dry_k);
	float on = smoothstep(0.0, 6.0, w) * left_k;

	float km = smoothstep(0.35, 0.65, m);
	vec4 o = over(vec4(0.0), mix(deep_col.rgb, body_col.rgb, km), on * (0.34 + 0.06 * km));
	// 눈 가루: 가장자리 쪽과 군데군데
	o = over(o, core_col.rgb, on * (0.34 * smoothstep(110.0, 0.0, w) + 0.28 * smoothstep(0.66, 0.82, m)) * (0.35 + 0.65 * smoothstep(0.45, 0.6, g)));
	// 유리처럼 멈춰 있는 빛
	float s = p.x * 0.8 + p.y + 90.0 * (m - 0.5);
	vec3 b = vec3(s + 95.0, s + 52.0, s - 170.0) / vec3(20.0, 8.0, 15.0);
	o = over(o, hot_col.rgb, on * dot(exp(-b * b), vec3(0.30, 0.26, 0.20)));
	// 금 간 흰 결 (먼저 뻗는다)
	float fast = min(open * 1.15, 1.0);
	float line = max(cracks(r, a, 7.0, 0.0, 2.8, fast, 0.0), cracks(r, a, 14.0, 120.0, 1.5, fast, 0.37));
	o = over(o, hot_col.rgb, on * line * 0.85);
	// 가장자리: 가는 그늘과 밝은 얼음 턱
	o = over(o, ink_col.rgb, smoothstep(-5.0, -1.0, w) * (1.0 - smoothstep(-1.0, 3.0, w)) * left_k * 0.35);
	o = over(o, hot_col.rgb, smoothstep(-1.0, 1.5, w) * (1.0 - smoothstep(3.0, 8.0 + 8.0 * g, w)) * left_k * 0.85);
	// 흩뿌린 눈 알갱이
	vec2 cell = floor(p / 15.0);
	float h = hash(cell.x * 1.7 + cell.y * 9.3);
	vec2 q = (fract(p / 15.0) - 0.5 - (vec2(hash(h * 91.0), hash(h * 57.0)) - 0.5) * 0.6) * 15.0;
	o = over(o, hot_col.rgb, (1.0 - smoothstep(0.6, 2.1 + 1.2 * hash(h * 13.0), length(q))) * step(0.84, h) * smoothstep(-34.0, 6.0, w) * left_k * 0.8);
	COLOR = o;
}
