shader_type canvas_item;
// 4군 눈사태의 바닥과 눈 더미 (EventArt, 31): 덮쳐 오는 눈의 그늘이 짙어지고 성긴 눈가루가 떨어진다 → 성긴 눈의 앞머리가 위 끝에서 쓸려 내려와 칠 때 아래 끝에 닿는다 → 아래부터 녹아 걷힌다.
// UV = 가운데에서 px. 그리기 한 번.
#include "res://shaders/flow_common.gdshaderinc"

uniform vec2 half_px = vec2(300.0, 200.0);  // 맞는 넓이의 절반
uniform float corner = 0.0;  // 맞는 자리의 둥근 모서리 px (BattleEventData.corner)
uniform vec2 way = vec2(0.0, 1.0);
uniform float run = 0.0;   // 흐른 px (소용돌이는 라디안)
uniform float grow = 0.0;  // 예고 0 → 1
uniform float hit = 0.0;   // 쳤다
uniform float fall = 0.0;  // 눈 더미의 앞머리 0 위 끝 → 1 아래 끝
uniform float gone = 0.0;  // 꼬리부터 걷힘 0 → 1

// 공용 잡음을 L px 굽이로 읽는다.
float at_px(vec2 p, float l) {
	return n(p * 0.107 / l);
}

const float OUT = 40.0;  // 둘레가 맞는 자리 밖으로 부푸는 끝 px (EventArt.OUT_SNOW가 이보다 크다)

// 맞는 자리의 둘레까지 px (안이 +, EventPlan.round_px와 같은 식).
float round_px(vec2 p) {
	vec2 q = abs(p) - half_px + vec2(corner);
	return corner - length(max(q, vec2(0.0))) - min(max(q.x, q.y), 0.0);
}

// 눈 더미의 둘레까지 (px, 안이 +): 양옆은 둥근 혀, 위아래는 가운데가 부푼 굽이라 곧은 변이 없다 (12-26).
// 맞는 자리보다 바깥으로 부푼다: 안으로는 어디서나 14를 넘지 않아 눈이 없는데 맞는 자리가 없다.
float ragged(vec2 p) {
	vec2 q = abs(p) - half_px;
	float hard = -(length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0));
	float mid = 1.0 - min(abs(p.x) / half_px.x, 1.0);
	vec2 c = q - vec2(16.0, 6.0 + 16.0 * mid) + vec2(92.0);
	float soft = 92.0 - length(max(c, vec2(0.0))) - min(max(c.x, c.y), 0.0);
	float rag = (at_px(p + seed * 900.0, 120.0) - 0.5) * 62.0 + (at_px(p + seed * 500.0, 34.0) - 0.5) * 34.0 + (at_px(p + seed * 300.0, 13.0) - 0.5) * 12.0;
	rag = rag > 0.0 ? 22.0 * tanh(rag / 22.0) : 20.0 * tanh(rag / 20.0);
	return clamp(soft + rag, round_px(p) - 14.0, hard + OUT);
}

void fragment() {
	vec2 p = UV;
	float d = ragged(p);
	float tall = half_px.y + OUT;
	float e = (p.y + tall) / (2.0 * tall);  // 0 = 위 끝
	float lag = (at_px(vec2(p.x, seed * 700.0), 46.0) - 0.5) * 0.9;
	float cover = smoothstep(-2.0, 5.0, d);
	float left = smoothstep(0.0, 0.12, 1.0 - e + lag * 0.6 + 0.3 - gone * 1.7);
	float hair = at_px(vec2(p.x * 0.35, p.y), 13.0);  // 붓 결
	float dark = cover * left * mix(smoothstep(0.0, 0.25, grow) * (0.28 + 0.30 * grow), 0.2, hit) * (0.72 + 0.5 * hair);
	dark *= smoothstep(-4.0, 26.0, d + (hair - 0.5) * 50.0);
	vec4 o = over(vec4(0.0), mix(ink_col.rgb, deep_col.rgb, 0.45), dark);
	// 성긴 눈가루: 크기와 빠르기가 제각각
	for (int i = 0; i < 2; i++) {
		float w = 34.0 + 25.0 * float(i);
		float col_i = floor(p.x / w);
		float hs = fract(sin(col_i * 41.3 + float(i) * 7.7 + seed * 11.0) * 43758.5453);
		vec2 g = vec2(p.x / w, (p.y - run * (0.32 + 0.4 * hs)) / (w * 1.9) + hs * 5.0);
		vec2 k = floor(g);
		vec3 h = fract(sin(vec3(dot(k, vec2(12.9898, 78.233)), dot(k, vec2(39.346, 11.135)), dot(k, vec2(73.156, 52.235))) + float(i) * 3.1) * 43758.5453);
		vec2 f = (g - k - 0.2 - 0.6 * h.xy) * vec2(w, w * 1.9);
		float size = mix(1.6, 5.2, h.z * h.z);
		float lump = length(f * vec2(1.0, 0.75)) + (at_px(p, 5.0) - 0.5) * size;
		o = over(o, hot_col.rgb, (1.0 - smoothstep(size * 0.6, size, lump)) * step(1.0 - 0.75 * grow, h.x) * cover * (1.0 - hit) * 0.95);
	}
	// 쓸려 내려온 눈 (35): 흰 판 한 장이 아니라 아래로 쏠린 결로 성기게 덮여 땅이 비친다. 덩이와 고랑(EventSlide)이 그 위의 주인공.
	float lobe = (1.0 - at_px(vec2(p.x, seed * 400.0), 62.0)) * 90.0 + (1.0 - at_px(vec2(p.x, seed * 900.0), 17.0)) * 34.0;
	float f = -tall + fall * (2.0 * tall + 10.0) - p.y - lobe * (1.0 - fall * fall);
	float front = smoothstep(0.0, 26.0, f) * step(0.001, fall);
	if (front > 0.0) {
		vec2 q = vec2(p.x + (at_px(p + seed * 200.0, 90.0) - 0.5) * 40.0, p.y * 0.55);  // 내려온 쪽으로 긴 결
		float streak = at_px(q + seed * 600.0, 26.0) * 0.55 + at_px(q + seed * 100.0, 64.0) * 0.45;
		float fine = at_px(p, 9.0);
		float bare = 0.5 + 0.2 * (1.0 - smoothstep(0.0, 62.0, d)) + 0.55 * smoothstep(0.0, 1.0, gone * 1.7 - (1.0 - e) * 0.7);  // 둘레로 갈수록 성기고, 걷힐 때는 아래부터 녹아 성겨진다
		float bite = 130.0 * at_px(vec2(p.x, seed * 250.0), 74.0) + 40.0 * at_px(vec2(p.x, seed * 750.0), 21.0) - 30.0;  // 윗변은 줄이 아니라 깊이가 제각각인 틈
		bare += 0.6 * (1.0 - smoothstep(bite - 24.0, bite + 24.0, p.y + half_px.y));
		float thick = streak + (fine - 0.5) * 0.16 - bare;
		float lay = smoothstep(0.0, 0.07, thick) * front * smoothstep(-4.0, 14.0, d);
		float slope = streak - (at_px(q + vec2(-7.0, -4.0) + seed * 600.0, 26.0) * 0.55 + at_px(q + vec2(-7.0, -4.0) + seed * 100.0, 64.0) * 0.45);
		float lit = 0.42 + slope * 2.6 + thick * 1.1 + (fine - 0.5) * 0.3;
		vec3 c = mix(body_col.rgb, core_col.rgb, smoothstep(0.18, 0.46, lit));
		c = mix(c, hot_col.rgb, smoothstep(0.5, 0.76, lit));
		o = over(o, c, lay * 0.94);
	}
	COLOR = o;
}
