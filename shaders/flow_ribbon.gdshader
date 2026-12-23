shader_type canvas_item;
// 그림 없이 그리는 쓸기 (12-23 사용자 '이제 그림이 아닌 그래픽으로', FlowRibbonFx): 판정 부채를 따라 도는 띠 그물 위에서 잡음만으로 불의 꼴·결·끝을 만든다.
// UV.x = 길 (0 꼬리 → 1 끝), UV.y = 폭 (0 안 → 1 밖 = 판정 끝). 결은 쓸고 가는 쪽으로 흐르고, 하얀 심 → 노랑 → 몸 → 짙은 끝 → 얇은 먹, 꼬리부터 삭아 재가 된다.
// 색·빠르기·거칠기는 모두 FlowRibbonData (물·눈·흙·독도 값만 바꿔 쓴다). 화면 읽기 없음, 그리기 한 번.

#include "res://shaders/flow_common.gdshaderinc"

uniform float head = 1.0;    // 끝이 간 몫
uniform float burn = 0.0;    // 삭은 몫
uniform float cooled = 0.0;  // 그어진 뒤 식은 몫
uniform float flow = 0.0;    // 결이 흘러간 길이
uniform float aspect = 8.0;  // 길이 : 폭
uniform float hair_k = 1.0;    // 붓털 촘촘함
uniform float tongue_k = 1.0;  // 불혀 (안쪽 가장자리가 갈라지는 세기)
uniform float gap_k = 1.0;     // 마른 붓 틈
uniform float lick_k = 0.0;    // 바깥 불혀: 가장자리를 조금 물리고 두세 군데만 판정 끝까지 뻗는다
uniform float tip_k = 0.28;    // 그어지는 끝의 굵기 몫 (1 = 뭉툭, 무거운 도끼)
uniform float powder_k = 0.0;  // 바깥 끝에서 흩날리는 가루 (눈·흙), 판정 끝 안에서
uniform float ink_k = 0.85;
uniform float glow_k = 1.0;    // 밝은 심의 몫
varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

void fragment() {
	float s = UV.x;
	float v = UV.y;
	float hair = n(vec2(s * aspect * 0.055 * hair_k - flow * 0.22 + seed, v * 1.15 * hair_k + seed));
	float wisp = n(vec2(s * aspect * 0.16 - flow * 0.5, v * 0.42 + 0.5 + seed));
	float tongue = n(vec2(s * aspect * 0.10 - flow * 0.36 + 0.3, v * 0.55 + 0.2 + seed));
	float q = s / max(head, 0.01);
	float env = smoothstep(0.0, 0.42, q) * (1.0 - (1.0 - tip_k) * smoothstep(0.80, 1.0, q));  // 꼬리는 가늘게, 끝은 뾰족
	float inner = 0.98 - env * 0.98;
	float f = (v - inner) / max(1.0 - inner, 0.06);
	float fc = clamp(f, 0.0, 1.0);
	float gap = mix(1.0, smoothstep(0.30, 0.62, hair + fc * 0.42 + 0.06 - 0.30 * burn), gap_k);
	float rag = (tongue - 0.5) * 1.7 * tongue_k * (1.0 - fc * 0.8) + (hair - 0.5) * 0.7;
	float room = 0.16 * lick_k * (1.0 - smoothstep(0.48, 0.66, soft_n(vec2(s * aspect * 0.075 - flow * 0.16 + seed * 2.0, seed + 0.3))));
	float shape = min(f + rag * 0.55 + 0.02, (1.0 - room - v) * 7.0 + (hair - 0.42) * 1.6);
	shape = min(shape, (head - s) * 9.0 + (hair - 0.5) * 2.2);
	shape = min(shape, q * 6.0 + (hair - 0.62) * 2.2);
	float keep = hair * 0.55 + wisp * 0.45 + 0.02 - (burn * 1.62 - 0.62 * q - 0.10 * fc);
	float alpha = smoothstep(0.0, 0.12, shape) * smoothstep(-0.02, 0.07, keep) * (0.12 + 0.88 * gap) * step(0.02, gap);
	float heat = 0.62 * smoothstep(0.25, 0.95, f) + 0.30 * (1.0 - clamp((head - s) * 1.5, 0.0, 1.0)) + (hair - 0.5) * 0.75 + (wisp - 0.5) * 0.25
			- burn * 0.75 - 0.16 * cooled - 0.10;
	vec3 c = heat_col(heat * glow_k + 0.06);
	c = mix(c, mix(ash_dark.rgb, ash_light.rgb, smoothstep(0.35, 0.65, hair)), smoothstep(0.25, 0.8, burn + (0.5 - f) * 0.5 + (wisp - 0.5) * 0.5) * smoothstep(0.0, 0.25, burn));
	float rim = max(1.0 - smoothstep(0.05, 0.26, min(shape, keep * 2.2 + 0.08)), (1.0 - smoothstep(0.35, 0.8, gap)) * 0.85);
	c = mix(c, ink_col.rgb, rim * ink_k);
	if (powder_k > 0.0) {  // 띠를 조금 물린 바깥 자리와 삭는 꼬리에서 결을 따라 날리는 가루
		float fleck = smoothstep(0.66, 0.72, n(vec2(s * aspect * 0.42 - flow * 0.9 + seed, v * 1.7 - flow * 0.25)));
		float zone = smoothstep(0.55, 0.90, v) * (1.0 - smoothstep(0.96, 1.0, v)) * step(s, head) * smoothstep(0.05, 0.3, q);
		float pa = fleck * zone * powder_k * (1.0 - smoothstep(0.75, 1.0, burn));
		c = mix(c, hot_col.rgb, pa * (1.0 - alpha));
		alpha = max(alpha, pa);
	}
	COLOR = vec4(c, alpha) * vcol;
}
