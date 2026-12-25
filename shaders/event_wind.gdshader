shader_type canvas_item;
// 만주 눈보라의 바닥 (EventArt, 31): 바람이 부는 쪽으로 눈 줄기가 땅을 쓸고 지나간다. 예고 동안 바람 앞이 맞는 넓이를 건너오고, 끝나면 바람 뒤부터 걷힌다.
// UV = 가운데에서 px. 그림 파일 없음, 그리기 한 번.
#include "res://shaders/flow_common.gdshaderinc"

uniform vec2 half_px = vec2(300.0, 200.0);  // 맞는 넓이의 절반
uniform vec2 way = vec2(0.0, 1.0);
uniform float run = 0.0;   // 흐른 px (소용돌이는 라디안)
uniform float grow = 0.0;  // 예고 0 → 1
uniform float hit = 0.0;   // 쳤다
uniform float gone = 0.0;  // 꼬리부터 걷힘 0 → 1

// 공용 잡음을 L px 굽이로 읽는다.
float at_px(vec2 p, float l) {
	return n(p * 0.107 / l);
}

// 맞는 네모의 둘레까지 (px, 안이 +): 모서리를 둥글리고 들쭉날쭉하게. 바깥 8, 안 14를 넘지 않는다.
float ragged(vec2 p) {
	vec2 q = abs(p) - half_px;
	float hard = -(length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0));
	vec2 c = q + vec2(40.0);
	float soft = 40.0 - length(max(c, vec2(0.0))) - min(max(c.x, c.y), 0.0);
	float rag = (at_px(p + seed * 900.0, 70.0) - 0.5) * 60.0 + (at_px(p + seed * 500.0, 18.0) - 0.5) * 26.0;
	rag = rag > 0.0 ? 8.0 * tanh(rag / 8.0) : 14.0 * tanh(rag / 14.0);
	return clamp(soft + rag, hard - 14.0, hard + 8.0);
}

void fragment() {
	vec2 p = UV;
	float d = ragged(p);
	vec2 side = vec2(-way.y, way.x);
	float a = dot(p, way);
	float reach = dot(half_px, abs(way));
	float e = (a + reach) / (2.0 * reach);  // 0 = 바람이 오는 끝 → 1 = 가는 끝
	float wave = (at_px(vec2(a - run * 0.45, dot(p, side) * 0.6), 190.0) - 0.5) * 130.0;
	float b = dot(p, side) + wave;  // 줄기가 굽이친다
	float lag = (at_px(vec2(b, seed * 700.0), 40.0) - 0.5) * 0.5;  // 줄기마다 앞서거나 뒤처진다
	float on = smoothstep(0.0, 0.12, grow * 1.6 - e - lag * 0.8) * smoothstep(0.0, 0.15, e + lag * 0.6 + 0.2 - gone * 1.5);
	on *= smoothstep(-2.0, 10.0, d);
	float power = mix(0.7, 1.0, hit);
	float s1 = at_px(vec2((a - run) * 0.10, b), 17.0);
	float s2 = at_px(vec2((a - run * 1.35) * 0.075 + 300.0, b + 90.0), 9.0);
	float low = at_px(vec2((a - run) * 0.10, b - 6.0), 17.0);  // 줄기 아래 그늘
	float thick = smoothstep(0.54, 0.66, s1);
	float thin = smoothstep(0.62, 0.72, s2);
	float film = smoothstep(0.30, 0.62, at_px(p + vec2(seed * 300.0), 55.0) * 0.6 + s1 * 0.4);  // 땅에 앉은 눈
	vec4 o = over(vec4(0.0), deep_col.rgb, (0.16 + 0.26 * smoothstep(0.52, 0.62, low)) * on);
	o = over(o, mix(body_col.rgb, core_col.rgb, film), film * 0.42 * on * power);
	o = over(o, mix(core_col.rgb, hot_col.rgb, thick), thick * 0.82 * on * power);
	o = over(o, hot_col.rgb, thin * 0.7 * on * power);
	// 날리는 눈송이: 바람 쪽으로 길쭉한 점
	vec2 g = vec2((a - run * 1.7) / 74.0, b / 26.0);
	vec2 k = floor(g);
	vec2 h = fract(sin(vec2(dot(k, vec2(12.9898, 78.233)), dot(k, vec2(39.346, 11.135))) + seed * 9.0) * 43758.5453);
	vec2 f = (g - k - 0.25 - 0.5 * h) * vec2(74.0, 26.0);
	float flake = 1.0 - smoothstep(0.7, 1.0, length(f / vec2(6.0 + 10.0 * h.x, 2.2 + 1.8 * h.y)));
	o = over(o, hot_col.rgb, flake * step(0.35, h.x) * on);
	COLOR = o;
}
