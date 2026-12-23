shader_type canvas_item;
// 그림 없이 그리는 쓸기 (12-23 사용자 '이제 그림이 아닌 그래픽으로', FlowRibbonFx): 판정 부채를 따라 도는 띠 그물 위에서 잡음만으로 불의 꼴·결·끝을 만든다.
// UV.x = 길 (0 꼬리 → 1 끝), UV.y = 폭 (0 안 → 1 밖 = 판정 끝). 결은 쓸고 가는 쪽으로 흐르고, 밝은 심 → 몸 → 그늘 → 얇은 먹, 꼬리부터 삭아 재가 된다.
// 색·빠르기·거칠기는 모두 FlowRibbonData (물·눈·흙·독도 값만 바꿔 쓴다). 화면 읽기 없음, 그리기 한 번.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 core_col : source_color = vec4(1.0, 0.89, 0.63, 1.0);
uniform vec4 body_col : source_color = vec4(0.92, 0.38, 0.1, 1.0);
uniform vec4 deep_col : source_color = vec4(0.66, 0.2, 0.03, 1.0);
uniform vec4 ash_col : source_color = vec4(0.56, 0.54, 0.525, 1.0);
uniform vec4 ink_col : source_color = vec4(0.18, 0.15, 0.14, 1.0);
uniform float head = 1.0;    // 끝이 간 몫
uniform float burn = 0.0;    // 삭은 몫
uniform float cooled = 0.0;  // 그어진 뒤 식은 몫
uniform float flow = 0.0;    // 결이 흘러간 길이
uniform float aspect = 8.0;  // 길이 : 폭
uniform float seed = 0.0;
uniform float hair_k = 1.0;    // 붓털 촘촘함
uniform float tongue_k = 1.0;  // 불혀 (안쪽 가장자리가 갈라지는 세기)
uniform float gap_k = 1.0;     // 마른 붓 틈
uniform float ink_k = 0.85;
uniform float glow_k = 1.0;    // 밝은 심의 몫
varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

float n(vec2 p) {
	return texture(noise_tex, p * 1.8).r;  // 공용 잡음(InkNoise)은 결이 굵어 1.8배로 읽는다
}

void fragment() {
	float s = UV.x;
	float v = UV.y;
	float hair = n(vec2(s * aspect * 0.055 * hair_k - flow * 0.22 + seed, v * 1.15 * hair_k + seed));
	float wisp = n(vec2(s * aspect * 0.16 - flow * 0.5, v * 0.42 + 0.5 + seed));
	float tongue = n(vec2(s * aspect * 0.10 - flow * 0.36 + 0.3, v * 0.55 + 0.2 + seed));
	float q = s / max(head, 0.01);
	float env = smoothstep(0.0, 0.42, q) * (1.0 - 0.72 * smoothstep(0.80, 1.0, q));  // 꼬리는 가늘게, 끝은 뾰족
	float inner = 0.98 - env * 0.98;
	float f = (v - inner) / max(1.0 - inner, 0.06);
	float fc = clamp(f, 0.0, 1.0);
	float gap = mix(1.0, smoothstep(0.30, 0.62, hair + fc * 0.42 + 0.06 - 0.30 * burn), gap_k);
	float rag = (tongue - 0.5) * 1.7 * tongue_k * (1.0 - fc * 0.8) + (hair - 0.5) * 0.7;
	float shape = min(f + rag * 0.55 + 0.02, (1.0 - v) * 7.0 + (hair - 0.42) * 1.6);
	shape = min(shape, (head - s) * 9.0 + (hair - 0.5) * 2.2);
	shape = min(shape, q * 6.0 + (hair - 0.62) * 2.2);
	float keep = hair * 0.55 + wisp * 0.45 + 0.02 - (burn * 1.62 - 0.62 * q - 0.10 * fc);
	float alpha = smoothstep(0.0, 0.12, shape) * smoothstep(-0.02, 0.07, keep) * (0.12 + 0.88 * gap) * step(0.02, gap);
	float heat = 0.62 * smoothstep(0.25, 0.95, f) + 0.30 * (1.0 - clamp((head - s) * 1.5, 0.0, 1.0)) + (hair - 0.5) * 0.75 + (wisp - 0.5) * 0.25
			- burn * 0.75 - 0.16 * cooled - 0.10;
	vec3 c = mix(deep_col.rgb, body_col.rgb, smoothstep(0.08, 0.36, heat));
	c = mix(c, core_col.rgb, smoothstep(0.60, 0.86, heat * glow_k));
	c = mix(c, ash_col.rgb, smoothstep(0.25, 0.8, burn + (0.5 - f) * 0.5 + (wisp - 0.5) * 0.5) * smoothstep(0.0, 0.25, burn));
	float rim = max(1.0 - smoothstep(0.05, 0.26, min(shape, keep * 2.2 + 0.08)), (1.0 - smoothstep(0.35, 0.8, gap)) * 0.85);
	c = mix(c, ink_col.rgb, rim * ink_k);
	COLOR = vec4(c, alpha) * vcol;
}
