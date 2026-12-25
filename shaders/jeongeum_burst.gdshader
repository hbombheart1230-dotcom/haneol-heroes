shader_type canvas_item;
render_mode blend_premul_alpha;
// 정음진 완성의 붓 띠 (JeongeumRibbonFx, 시제품 12-25): 띠 그물 하나에 바닥 빛 · 몸 높이 띠 · 획 조각 · 떨어지는 획이 다 들어 있다 (그리기 한 번).
// UV.x = 길 (0 꼬리 → 1 머리), UV.y = 폭 (-1 ~ 1). COLOR.r = 종류 (0 띠, 0.5 조각·획, 1 바닥 빛), g = 진행 (조각은 클수록 가는 가루로 부서짐), b = 씨앗, a = 진하기.
uniform vec4 hot : source_color = vec4(1.0, 0.96, 0.78, 1.0);
uniform vec4 gold : source_color = vec4(0.98, 0.78, 0.27, 1.0);
uniform vec4 deep : source_color = vec4(0.62, 0.38, 0.09, 1.0);
uniform vec4 ink : source_color = vec4(0.075, 0.05, 0.035, 1.0);
varying vec4 vc;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vc = COLOR;
}

void fragment() {
	float s = UV.x;
	float av = abs(UV.y);
	float seed = vc.b * 17.0;
	float prog = vc.g;
	if (vc.r > 0.75) {  // 바닥에 비친 빛: 부드럽고 넓게, 털 없이
		float g = pow(1.0 - av, 1.4) * smoothstep(0.0, 0.25, s) * vc.a;  // 띠 밑의 옅고 넓은 먹 번짐: 금빛 바닥과 떼어 놓는다
		COLOR = vec4(ink.rgb * g, g);
	} else {
		// 붓털: 길이 쪽으로 긴 결 (폭 방향으로 잘게). 꼬리쪽일수록 성겨 마른 붓
		float hair = vn(vec2(UV.y * 6.0 + seed, s * 2.4 + seed * 0.37));
		float hair2 = vn(vec2(UV.y * 15.0 + seed * 2.0, s * 3.1));
		float edge = (1.0 - av) + (hair - 0.5) * 0.55;
		float body = smoothstep(0.02, 0.28, edge);
		float dry = smoothstep(0.18, 0.62, hair * 0.6 + hair2 * 0.4 + s * 0.75);
		float a = body * mix(dry, 1.0, smoothstep(0.55, 0.95, s));
		// 붓털 갈래: 폭을 여러 가닥으로 나눠 꼬리쪽일수록 가닥마다 다른 길이에서 끊기고 사이가 벌어진다 (꼬리가 갈래로 풀림)
		float lane_x = (UV.y * 0.5 + 0.5) * 9.0;
		float lane_h = h21(vec2(floor(lane_x), seed));
		float lane_keep = smoothstep(lane_h * 0.85 - 0.05, lane_h * 0.85 + 0.12, s);
		float lane_gap = smoothstep(0.0, 0.2, fract(lane_x)) * smoothstep(1.0, 0.8, fract(lane_x));
		a *= mix(1.0, lane_keep * mix(0.35, 1.0, lane_gap), smoothstep(0.85, 0.25, s));
		a *= 0.82 + 0.18 * hair2;  // 가닥마다 진하기 달리
		// 조각은 진행할수록 가는 가루로 부서진다
		float crumb = vn(vec2(s * 9.0 + seed, UV.y * 4.0 + seed * 0.5));
		a *= 1.0 - smoothstep(crumb - 0.1, crumb + 0.1, prog * 1.1 - 0.1);
		a = clamp(a, 0.0, 1.0) * vc.a;
		float core = 1.0 - smoothstep(0.0, 0.55, av + (hair - 0.5) * 0.25);  // 가운데 밝고 가장자리는 마른 획
		vec3 c = mix(deep.rgb, gold.rgb, smoothstep(0.1, 0.55, edge + hair2 * 0.25));
		c = mix(c, hot.rgb, smoothstep(0.35, 0.8, core) * 0.9);  // 심은 거의 흰 상아빛
		c = mix(c, hot.rgb, clamp(core * smoothstep(0.1, 0.8, s) * 1.25, 0.0, 1.0));
		c = mix(c, deep.rgb * 0.8, (1.0 - smoothstep(0.08, 0.3, edge)) * 0.6);  // 검은 테 없이 바깥은 짙은 금
		COLOR = vec4(c * a, a);
	}
}
