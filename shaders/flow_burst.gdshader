shader_type canvas_item;
// 그림 없이 그리는 터짐 (12-23, FlowBurstFx): 네모 한 장 위에서 잡음만으로 불덩이가 0.08초에 거의 다 터지고 → 속부터 찢기며 삭고 → 연기가 갈래로 밀려난다.
// 하얀 덩어리가 먼저 번쩍, 큰 혀 대여섯이 길이 제각각으로 휘어 뻗고 던져진 쪽으로 쏠린다. 밑에 터짐과 함께 사라지는 옅은 그늘 (바닥에 남는 그을음 없음).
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
uniform float flash = 0.06;       // 하얀 덩어리가 떠 있는 초
uniform float rim_w = 0.10;       // 짙은 테 두께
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
	// 큰 혀 대여섯: 각을 따라 느리게 오르내리는 마루. 바깥으로 갈수록 한쪽으로 휜다.
	float b = 0.63 * r * (seed < 0.5 ? 1.0 : -1.0);
	vec2 bent = vec2(dir.x * cos(b) - dir.y * sin(b), dir.x * sin(b) + dir.y * cos(b));
	float lob = soft_n(bent * 0.21 + vec2(seed * 3.1, seed * 5.3));
	float lob2 = soft_n(bent * 0.36 + vec2(seed * 7.0, seed * 2.0));
	float ridge = smoothstep(0.36, 0.70, lob * 0.72 + lob2 * 0.28) * spike_k;
	float len = clamp(0.40 + 0.46 * ridge + 0.24 * side * side, 0.0, 1.0);
	vec2 g = p / (1.0 + 0.22 * clamp(t / 0.6, 0.0, 1.0));
	float big = soft_n(g * 0.16 + vec2(seed, seed * 1.3));
	float mid = soft_n(g * 0.34 + vec2(0.4 + seed, seed));
	float e = (0.46 + 0.54 * (1.0 - exp(-t / pop))) * (1.0 + 0.04 * clamp(t / 0.4, 0.0, 1.0));
	float reach = max(e * len * 0.985, 0.02);
	float q = r / reach;
	float burn = clamp((t - burn_from) / burn_time, 0.0, 1.0);
	float f = min(1.0 - q + (mid - 0.5) * 0.42 * far * rough + (big - 0.5) * 0.18, (1.0 - r) * 9.0);
	float hole = burn * 1.75 - 0.66 * min(q, 1.2) - 0.32 + (big - 0.5) * 1.5 + (mid - 0.5) * 0.45;
	vec4 c = vec4(0.0);
	float shade = clamp(1.0 - r / (reach * 1.1 + 0.02) + (mid - 0.5) * 0.5, 0.0, 1.0);
	c = over(c, ink_col.rgb, smoothstep(0.05, 0.5, shade) * shade_a * (1.0 - smoothstep(0.22, 0.6, t)) * step(r, 1.0));
	float k = t - smoke_from;
	if (k > 0.0) {
		vec2 s = p / (1.0 + 0.55 * (1.0 - exp(-k * 3.2))) - vec2(0.0, 0.10 * k);
		float p1 = soft_n(s * 0.27 + vec2(seed + 0.6, seed));
		float p2 = soft_n(s * 0.60 + vec2(0.2, seed));
		float puff = p1 * 0.62 + p2 * 0.38 + 0.20 * side - 0.06 - abs(length(s) - 0.36) * 0.45;
		float thr = 0.49 + 0.40 * pow(clamp(k / smoke_time, 0.0, 1.0), 1.3);
		float am = smoothstep(thr, thr + 0.10, puff) * (1.0 - smoothstep(0.86, 0.99, r));
		vec3 sc = mix(ash_dark.rgb, ash_light.rgb, smoothstep(0.38, 0.66, p2 * 0.6 + p1 * 0.4 - p.y * 0.12));
		c = over(c, sc, am * smoke_a * smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.75, 1.1, k / smoke_time)));
	}
	float heat = 1.12 - 0.74 * q + (big - 0.5) * 0.55 + (mid - 0.5) * 0.45 - burn * 0.16 - 0.26 * smoothstep(0.0, 0.16, t);
	float edge = min(f, 0.05 - hole);
	vec3 fc = mix(heat_col(heat), ink_col.rgb, (1.0 - smoothstep(0.05, 0.05 + rim_w, edge)) * 0.92);  // 얇은 짙은 테: 바닥과 뗀다
	c = over(c, fc, smoothstep(0.0, 0.045, f) * (1.0 - smoothstep(0.0, 0.05, hole)));
	// 첫 순간: 하얗게 밝은 덩어리 하나가 확 뜨고 바로 꺼진다.
	float fl = 1.0 - smoothstep(0.60, 0.72, r / ((0.62 + 0.38 * (1.0 - exp(-t / 0.018))) * 0.92) + (big - 0.5) * 0.5 + (mid - 0.5) * 0.22);
	c = over(c, mix(core_col.rgb, vec3(1.0), smoothstep(0.0, 0.5, fl)), fl * (1.0 - smoothstep(flash * 0.6, flash * 1.25, t)));
	COLOR = c * vcol;
}
