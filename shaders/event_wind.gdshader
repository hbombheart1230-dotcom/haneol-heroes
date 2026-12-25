shader_type canvas_item;
// 만주 눈보라의 바닥 (EventArt, 31): 바람이 부는 쪽으로 눈 줄기가 땅을 쓸고 지나간다. 예고 동안 바람 앞이 맞는 넓이를 건너오고, 끝나면 바람 뒤부터 걷힌다.
// UV = 가운데에서 px. 그림 파일 없음, 그리기 한 번.
#include "res://shaders/flow_common.gdshaderinc"

uniform vec2 half_px = vec2(300.0, 200.0);  // 맞는 넓이의 절반
uniform vec2 way = vec2(0.0, 1.0);
uniform vec2 bodies[12];  // 영웅과 적의 발 자리 (가운데에서 px, 없으면 아주 멀리)
uniform float run = 0.0;   // 흐른 px (소용돌이는 라디안)
uniform float grow = 0.0;  // 예고 0 → 1
uniform float hit = 0.0;   // 쳤다
uniform float gone = 0.0;  // 꼬리부터 걷힘 0 → 1

// 공용 잡음을 L px 굽이로 읽는다.
float at_px(vec2 p, float l) {
	return n(p * 0.107 / l);
}

// 맞는 네모의 둘레까지 (px, 안이 +): 모서리를 크게 둥글리고 들쭉날쭉하게. 바깥 8, 안 14 (모서리만 34)를 넘지 않는다.
float ragged(vec2 p) {
	vec2 q = abs(p) - half_px;
	float hard = -(length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0));
	vec2 c = q + vec2(110.0);
	float soft = 110.0 - length(max(c, vec2(0.0))) - min(max(c.x, c.y), 0.0);
	float rag = (at_px(p + seed * 900.0, 70.0) - 0.5) * 60.0 + (at_px(p + seed * 500.0, 18.0) - 0.5) * 26.0;
	rag = rag > 0.0 ? 8.0 * tanh(rag / 8.0) : 14.0 * tanh(rag / 14.0);
	return clamp(soft + rag, hard - mix(14.0, 34.0, smoothstep(-110.0, -20.0, min(q.x, q.y))), hard + 8.0);
}

// 바람 줄기 한 겹: 길 len px, 골 lane px. 줄기마다 머리(가는 쪽)는 뭉툭하고 꼬리는 가늘다. go = 흐른 px, few = 드문 정도.
float gusts(float a, float b, float len, float lane, float go, float few, float salt, float d) {
	float row = floor(b / lane);
	float hr = fract(sin(row * 41.37 + salt + seed * 17.0) * 43758.5453);
	float g = (a - go * (0.85 + 0.3 * hr)) / len + hr * 9.0;
	float k = floor(g);
	vec3 h = fract(sin(vec3(k * 12.9898 + row * 78.233, k * 39.346 + row * 11.135, k * 73.156 + row * 52.235) + salt) * 43758.5453);
	float f = (g - k) / mix(0.6, 1.0, h.y);  // 0 꼬리 → 1 머리
	float w = lane * 0.46 * mix(0.45, 1.0, h.z) * smoothstep(0.0, 0.8, f) * (1.0 - smoothstep(0.90, 1.0, f));
	float y = abs((b / lane - row - 0.5) * lane + (h.z - 0.5) * lane * 0.1);
	float dry = at_px(vec2(a * 0.06 + salt * 50.0, b * 1.4), 7.0);  // 마른 붓: 꼬리로 갈수록 갈라진다
	float body = 1.0 - smoothstep(w * 0.55, w + 0.6, y);
	body *= smoothstep(0.0, 12.0, d - 52.0 * hr * hr);  // 둘레에서 줄기마다 끝나는 데가 다르다
	return body * step(few, h.x) * smoothstep(0.30, 0.52, dry + f * 0.32) * step(0.8, w);
}

void fragment() {
	vec2 p = UV;
	float d = ragged(p);
	vec2 side = vec2(-way.y, way.x);
	float a = dot(p, way);
	float sd = dot(p, side);
	float reach = dot(half_px, abs(way));
	float e = (a + reach) / (2.0 * reach);  // 0 = 바람이 오는 끝 → 1 = 가는 끝
	float b = sd + 20.0 * sin(a * 0.0105 - run * 0.004 + seed * 6.0) + 9.0 * sin(a * 0.021 + sd * 0.008 - run * 0.007);  // 줄기가 함께 너울진다
	float lag = (at_px(vec2(b * 0.4, seed * 700.0), 30.0) - 0.5) * 0.7;  // 줄기마다 앞서거나 뒤처진다
	float left = smoothstep(-2.0, 6.0, d) * smoothstep(0.0, 0.15, e + lag * 0.6 + 0.3 - gone * 1.6);
	float on = left * smoothstep(0.0, 0.15, grow * 2.0 - e - lag * 0.8);
	float comb = at_px(vec2(a * 0.10, b), 9.0);  // 바람결
	left *= smoothstep(-6.0, 44.0, d + (comb - 0.5) * 90.0 - 4.0);  // 바탕의 둘레는 바람결을 따라 풀린다
	float here = left * smoothstep(0.0, 0.14, grow);  // 맞는 넓이 전체의 옅은 그늘: 예고 처음부터 (1초 전에 "여기"가 읽힘)
	float power = mix(0.8, 1.0, hit);
	float few = mix(0.45, 0.22, hit);
	float wide = gusts(a, b, 330.0, 46.0, run, few + 0.12, 3.0, d);
	float under = gusts(a, b - 7.0, 330.0, 46.0, run, few + 0.12, 3.0, d);  // 줄기 아래 그늘
	float mid = gusts(a, b + 13.0, 230.0, 27.0, run * 1.25, few + 0.1, 11.0, d);
	float fine = gusts(a, b + 5.0, 150.0, 12.0, run * 1.5, few + 0.3, 23.0, d);
	float film = smoothstep(0.42, 0.62, at_px(vec2(a * 0.45, b), 46.0));  // 바람 쪽으로 쓸린 땅의 눈
	float near = 1.0;  // 몸 앞에서는 획이 옅다
	for (int i = 0; i < 12; i++) {
		near = min(near, smoothstep(34.0, 104.0, length((p - bodies[i] + vec2(0.0, 26.0)) * vec2(1.0, 0.8))));
	}
	float ink = on * power * mix(0.28, 1.0, near);
	vec4 o = over(vec4(0.0), deep_col.rgb, 0.24 * here + 0.40 * under * on * mix(0.4, 1.0, near));
	o = over(o, core_col.rgb, (0.08 + 0.34 * film) * max(here * 0.5, on * left) * power);
	o = over(o, mix(body_col.rgb, core_col.rgb, 0.75), wide * 0.88 * ink);
	o = over(o, hot_col.rgb, max(mid * 0.95, fine * 0.85) * ink);
	COLOR = o;
}
