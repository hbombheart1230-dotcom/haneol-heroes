shader_type canvas_item;
// 4군 눈사태가 덮칠 자리의 바닥 (EventArt, 31): 위에서 덮쳐 오는 눈의 그늘이 짙어지고, 잔눈이 위 끝에서 줄줄이 흘러내린다. 끝나면 얇게 앉은 눈이 위부터 걷힌다.
// UV = 가운데에서 px. 그리기 한 번.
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
	float e = (p.y + half_px.y) / (2.0 * half_px.y);  // 0 = 위 끝
	float lag = (at_px(vec2(p.x, seed * 700.0), 46.0) - 0.5) * 0.7;
	float cover = smoothstep(-2.0, 5.0, d);
	float left = smoothstep(0.0, 0.2, e + lag * 0.5 + 0.25 - gone * 1.6);
	float hair = at_px(vec2(p.x * 0.35, p.y), 15.0);  // 붓 결
	float dark = cover * left * mix(smoothstep(0.0, 0.25, grow) * (0.30 + 0.30 * grow), 0.25, hit) * (0.72 + 0.5 * hair);
	vec4 o = over(vec4(0.0), mix(ink_col.rgb, deep_col.rgb, 0.45), dark);
	// 흘러내리는 잔눈: 줄기마다 앞 끝이 다르다
	float down = smoothstep(0.0, 0.08, grow * 1.25 - e * 0.9 - lag * 0.7);
	float vein = at_px(vec2(p.x + (at_px(p, 60.0) - 0.5) * 18.0, (p.y - run * 0.35) * 0.07), 12.0);
	float grain = at_px(p - vec2(0.0, run * 0.35), 5.0);
	float roll = smoothstep(0.55, 0.66, vein) * smoothstep(0.40, 0.58, at_px(p - vec2(0.0, run * 0.35), 11.0) * 0.6 + grain * 0.4) * down * cover * (1.0 - hit);
	o = over(o, mix(core_col.rgb, hot_col.rgb, grain), roll * 0.92);
	// 덮친 뒤 땅에 앉은 눈
	float film = smoothstep(0.44, 0.60, at_px(p, 60.0) * 0.45 + at_px(p, 9.0) * 0.25 + hair * 0.3);
	o = over(o, mix(body_col.rgb, hot_col.rgb, film), hit * cover * left * (0.18 + 0.42 * film));
	COLOR = o;
}
