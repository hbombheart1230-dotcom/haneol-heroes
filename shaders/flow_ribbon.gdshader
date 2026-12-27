shader_type canvas_item;
// 그림 없이 그리는 큰 베기 (12-23 사용자 '이제 그림이 아닌 그래픽으로', FlowRibbonFx): 판정 부채를 안쪽 깊이까지 채우는 띠 그물 위에서 잡음만으로 한 획을 만든다.
// 한 획 안에 먹에 가까운 몸 → 원소색 → 하얀 결이 다 있고(강약), 안쪽과 꼬리는 혀로 갈라져 비친다. 처음에 확 나가 끝에서 눌러앉고, 삭은 뒤 쓸린 결이 바닥에 남았다 마른다.
// UV.x = 길 (0 꼬리 → 1 끝), UV.y = 폭 (0 안 → 1 밖 = 판정 끝). 값은 FlowRibbonData, 색은 FlowPaletteData. 화면 읽기 없음, 그리기 한 번.
#include "res://shaders/flow_common.gdshaderinc"

uniform float head = 1.0;    // 끝이 간 몫
uniform float burn = 0.0;    // 삭은 몫
uniform float trace_t = 0.0; // 남은 결이 마른 몫
uniform float flow = 0.0;    // 결이 흘러간 길이
uniform float aspect = 3.0;  // 길이 : 폭
uniform float hair_k = 1.0;    // 붓털 촘촘함
uniform float cover = 0.0;     // 채움 더하기 (+ = 꽉 찬 물, - = 성긴 바람)
uniform float glow_k = 1.0;    // 밝은 결
uniform float dark = 0.0;      // 몸을 짙게
uniform float ink_k = 0.8;     // 짙은 테
uniform float powder_k = 0.0;  // 바깥 끝에서 흩날리는 가루
uniform float uneven = 0.0;    // 결을 고르지 않게 (굵은 것 몇 + 가는 것, 끝에서 갈라짐)
uniform float age = 0.0;       // 나온 뒤 초
uniform float thick = 0.6;     // 띠 깊이 (판정 반지름의 몫)
uniform vec2 halo = vec2(0.0); // 판정 밖 옅은 가루: x 옆으로 (길의 몫), y 밖으로 (폭의 몫). 0 = 없음
uniform float trace_a = 0.8;   // 남는 결의 진하기
uniform float lead = 0.0;      // 앞머리를 하얗게 달굼 (33)
varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

void fragment() {
	float s = UV.x;
	float v = UV.y;
	float x = s * aspect;
	float q = s / max(head, 0.01);
	float wx = soft_n(vec2(x * 0.10 - flow * 0.15 + seed * 4.0, v * 0.5 + seed)) - 0.5;  // 결을 휘게
	float vo = v;
	float fray = smoothstep(0.62, 1.0, q);
	v += uneven * ((soft_n(vec2(seed * 7.0, v * 0.55 + seed)) - 0.5) * 0.13 + fray * fray * (soft_n(vec2(seed * 3.0 + 0.4, v * 0.62 + seed * 2.0)) - 0.5) * 0.22);
	float a1 = soft_n(vec2(x * 0.060 - flow * 0.16 + seed + wx * 0.04, v * 0.62 + wx * 0.12 + seed * 2.0));
	float a2 = n(vec2(x * 0.034 - flow * 0.10 + seed * 3.0 + wx * 0.03, (v * 1.55 + wx * 0.16) * hair_k + seed));
	float a3 = n(vec2(x * 0.022 - flow * 0.07 + seed * 5.0, (v * 3.3 + wx * 0.18) * hair_k + seed * 3.0));
	float wisp = soft_n(vec2(x * 0.10 - flow * 0.22, v * 0.4 + 0.5 + seed));
	float fine = smoothstep(0.42, 0.62, soft_n(vec2(seed * 5.0 + 0.2, v * 0.8 + seed * 4.0)));  // 가는 털이 모인 줄과 굵은 줄
	a3 = 0.5 + (a3 - 0.5) * (1.0 - uneven * (0.45 + 0.47 * (1.0 - fine)));
	a2 = 0.5 + (a2 - 0.5) * (1.0 + uneven * 0.25 * (1.0 - fine));
	float lock = n(vec2(x * 0.012 + seed * 2.0, v * 1.1 + seed * 6.0));  // 가닥마다 다른 길이
	v = vo;
	// 채움: 바깥 가운데가 두껍고 안쪽·꼬리·앞으로 갈수록 성겨 혀가 된다
	float b = 0.52 + cover + 0.30 * smoothstep(0.55, 0.80, v) - 1.0 * (1.0 - smoothstep(0.0, 0.60, v)) - 0.95 * pow(1.0 - smoothstep(0.0, 0.50, q), 1.4)
			- 0.30 * smoothstep(0.90, 1.0, q) - 0.16 * smoothstep(0.90, 1.0, v);
	float f = b + (a1 - 0.5) * 1.25 + (a2 - 0.5) * 1.05 + (a3 - 0.5) * 0.45;
	f = min(f, (1.0 - v) * 9.0 + (a2 - 0.42) * 1.2);
	f = min(f, (head - s) * (9.0 - 3.0 * uneven) + (a2 - 0.5) * 1.4 + uneven * (lock - 0.62) * 2.6);
	f = min(f, q * 7.0 + (a2 - 0.6) * 2.0);
	float keep = a2 * 0.55 + wisp * 0.45 + 0.02 - (burn * 1.55 - 0.58 * q - 0.10 * v);
	float alpha = smoothstep(0.0, 0.07, f) * smoothstep(-0.02, 0.06, keep);
	// 농담
	float fr = (q - 0.80) / 0.17;
	float front = exp(-fr * fr) * smoothstep(0.25, 0.75, v);
	float tone = 0.15 - dark + (a2 - 0.5) * 0.95 + (a3 - 0.5) * 1.05 + (a1 - 0.5) * 0.75 - 0.10 * (1.0 - smoothstep(0.0, 0.4, f)) - burn * 0.06
			+ glow_k * (0.85 * front * smoothstep(0.34, 0.62, a2 * 0.6 + a3 * 0.4) + 0.42 * smoothstep(0.80, 0.95, v) * smoothstep(0.36, 0.60, a1));
	float ld = (q - 0.90) / 0.20;
	tone += lead * exp(-ld * ld) * smoothstep(0.05, 0.45, v) * (0.55 + 0.9 * a1) * (1.0 - burn);
	vec3 c = mix(ink_col.rgb, heat_col(tone), smoothstep(0.02, 0.22, tone));
	c = mix(c, ink_col.rgb, (1.0 - smoothstep(0.02, 0.12, min(f, keep * 1.5 + 0.06))) * ink_k);
	c = mix(c, mix(ash_dark.rgb, ash_light.rgb, a2), smoothstep(0.35, 0.95, burn + (wisp - 0.5) * 0.6) * 0.7);
	// 바닥에 쓸린 결: 획이 삭는 동안 드러나 trace 동안 마른다
	float line = a3 * 0.6 + a2 * 0.4;
	float ta = smoothstep(0.53, 0.58, line) * smoothstep(0.05, 0.25, v) * (1.0 - smoothstep(0.93, 1.0, v)) * smoothstep(0.0, 0.12, s) * step(s, head)
			* smoothstep(0.1, 0.5, burn) * (1.0 - smoothstep(0.35, 1.0, trace_t + (a2 - 0.5) * 0.5)) * trace_a;
	vec4 o = vec4(0.0);
	if (halo.y > 0.0) {  // 판정 밖: 흩날리는 옅은 가루뿐 — 바닥이 비쳐 위험해 보이지 않는다
		float r = 1.0 - (1.0 - v) * thick;
		float go = age * 0.9;
		float away = max((v - 1.0) / halo.y, max(-s, s - 1.0) / halo.x);
		float zone = smoothstep(-0.12, 0.05, away) * (1.0 - smoothstep(0.35, 1.0, away)) * smoothstep(0.35, 0.6, r);
		float specks = smoothstep(0.70, 0.76, n(vec2(s * 0.44 - go * 0.35 + seed, r * 1.5 - go * 0.30))) * 0.5
				+ smoothstep(0.74, 0.80, n(vec2(s * 1.21 - go * 0.5 + 0.4, r * 2.2 - go * 0.5 + seed))) * 0.6;
		float haze = smoothstep(0.52, 0.80, soft_n(vec2(s * 0.35 - go * 0.3 + seed, r * 0.7 - go * 0.35))) * 0.26;
		o = vec4(hot_col.rgb, min(specks + haze, 0.6) * zone * smoothstep(0.02, 0.09, age) * (1.0 - smoothstep(0.35, 0.8, age)));
	}
	o = over(o, mix(ink_col.rgb, ash_light.rgb, smoothstep(0.54, 0.62, a3)), ta);
	o = over(o, c, alpha);
	if (powder_k > 0.0) {
		float fk = smoothstep(0.67, 0.72, n(vec2(x * 0.5 - flow * 0.9 + seed, v * 1.9 - flow * 0.3)));
		o = over(o, hot_col.rgb, fk * smoothstep(0.45, 0.9, v) * (1.0 - smoothstep(0.96, 1.0, v)) * step(s, head) * smoothstep(0.05, 0.3, q)
				* (1.0 - smoothstep(0.7, 1.0, burn)) * powder_k * (1.0 - alpha));
	}
	COLOR = o * vcol;
}
