shader_type canvas_item;
// 그림 없이 그리는 터짐 (12-23, FlowBurstFx): 네모 한 장 위에서 잡음만으로 불덩이가 0.08초에 거의 다 터지고 → 속부터 찢기며 삭고 → 연기가 갈래로 밀려난다.
// 드물게 긴 혀 한둘과 던져진 쪽 쏠림 (고른 갈래 = 꽃·단풍잎이라 피함). 밑에 터짐과 함께 사라지는 옅은 그늘 (바닥에 남는 그을음 없음).
// UV 한 변 = 판정 지름: 보이는 끝 = 맞는 끝. 화면 읽기 없음, 그리기 한 번.
#include "res://shaders/flow_common.gdshaderinc"

uniform float t = 0.0;
uniform vec2 lean = vec2(1.0, 0.0);
uniform float pop = 0.026;        // 터지는 빠르기 (작을수록 빠름)
uniform float burn_from = 0.08;
uniform float burn_time = 0.38;
uniform float smoke_from = 0.10;
uniform float smoke_time = 0.80;
uniform float smoke_a = 0.78;
uniform float shade_a = 0.42;
uniform float spike_k = 1.0;      // 긴 혀
uniform float rough = 1.0;        // 가장자리 거칠기
varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	vec2 dir = p / max(r, 0.001);
	float side = clamp(0.5 + 0.5 * dot(dir, lean), 0.0, 1.0);
	float far = smoothstep(0.18, 0.55, r);  // 가운데로 모이는 가는 줄 없음
	float spike = pow(smoothstep(0.52, 0.86, soft_n(dir * 0.34 + vec2(seed * 3.1, seed * 5.3))), 1.3) * spike_k;
	float fine = soft_n(dir * 0.95 + vec2(seed * 5.3 + 0.2, seed * 9.0));
	float len = clamp(0.52 + 0.20 * fine + 0.50 * spike * (0.25 + 0.75 * side) + 0.30 * pow(side, 2.0), 0.0, 1.0);
	vec2 g = p / (1.0 + 0.30 * clamp(t / 0.6, 0.0, 1.0));
	float bil = soft_n(g * 0.40 + vec2(seed, seed * 1.3));
	float bil2 = soft_n(g * 0.9 + vec2(0.4 + seed, seed));
	float th = atan(p.y, p.x) / TAU;
	float hair = texture(noise_tex, vec2(th * 7.0 + seed, r - t * 1.6)).r;  // 정수 배라 이음매가 없다
	float e = (0.42 + 0.58 * (1.0 - exp(-t / pop))) * (1.0 + 0.05 * clamp(t / 0.4, 0.0, 1.0));
	float reach = max(e * len * 0.97, 0.02);
	float q = r / reach;
	float burn = clamp((t - burn_from) / burn_time, 0.0, 1.0);
	float f = 1.0 - q + ((hair - 0.5) * 0.70 * smoothstep(0.35, 1.0, q) + (bil2 - 0.5) * 0.45) * far * rough + (bil - 0.5) * 0.30;
	f = min(f, (1.0 - r) * 8.0);
	float hole = burn * 1.85 - 0.62 * min(q, 1.2) - 0.30 + (bil - 0.5) * 1.25 + (bil2 - 0.5) * 0.65;
	vec4 c = vec4(0.0);
	float shade = clamp(1.0 - r / (reach * 1.12 + 0.02) + (bil2 - 0.5) * 0.7, 0.0, 1.0);
	c = over(c, ink_col.rgb, smoothstep(0.05, 0.5, shade) * shade_a * (1.0 - smoothstep(0.22, 0.6, t)) * step(r, 1.0));
	float k = t - smoke_from;
	if (k > 0.0) {
		vec2 s = p / (1.0 + 0.55 * (1.0 - exp(-k * 3.2))) - vec2(0.0, 0.10 * k);
		float p1 = soft_n(s * 0.62 + vec2(seed + 0.6, seed));
		float p2 = soft_n(s * 1.3 + vec2(0.2, seed));
		float puff = p1 * 0.62 + p2 * 0.38 + 0.20 * side - 0.06 - abs(length(s) - 0.36) * 0.45;
		float thr = 0.47 + 0.40 * pow(clamp(k / smoke_time, 0.0, 1.0), 1.3);
		float am = smoothstep(thr, thr + 0.10, puff) * (1.0 - smoothstep(0.86, 0.99, r));
		vec3 sc = mix(ash_dark.rgb, ash_light.rgb, smoothstep(0.38, 0.66, p2 * 0.6 + p1 * 0.4 - p.y * 0.12));
		c = over(c, sc, am * smoke_a * smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.75, 1.1, k / smoke_time)));
	}
	float heat = 1.18 - 0.66 * q + (bil - 0.5) * 0.95 + (bil2 - 0.5) * 0.60 + (hair - 0.5) * 0.35 * far - burn * 0.12
			- 0.30 * smoothstep(0.0, 0.16, t) + 0.35 * (1.0 - smoothstep(0.0, 0.05, t));
	vec3 fc = mix(heat_col(heat), ink_col.rgb, (1.0 - smoothstep(0.02, 0.13, min(f, 0.03 - hole))) * 0.8);
	c = over(c, fc, smoothstep(0.0, 0.09, f) * (1.0 - smoothstep(0.0, 0.08, hole)));
	COLOR = c * vcol;
}
