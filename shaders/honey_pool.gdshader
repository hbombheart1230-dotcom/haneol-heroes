shader_type canvas_item;
// 끈끈한 꿀 웅덩이 (HoneyPool, 29 묵포공): 두껍게 고인 호박빛 꿀이 느리게 번진다. 물보다 두껍고(밝은 턱 + 안쪽 그늘), 얼음과 달리 느린 흐름이 있다.
// UV = 떨어진 자리에서의 px. 네모 하나, 그리기 한 번, 잡음 읽기 두 번.
#include "res://shaders/flow_common.gdshaderinc"

uniform float t = 0.0;
uniform float hit = 130.0;
uniform float reach = 260.0;
uniform float grow = 0.6;
uniform float dry_k = 0.0;

float tile(vec2 p) {
	return textureLod(noise_tex, fract(p * 1.8), 0.0).r;
}

void fragment() {
	vec2 p = UV;
	float r = length(p);
	float a = atan(p.y, p.x);
	float m = tile(p / 560.0 + seed + vec2(0.0, t * 0.004));
	float g = tile(p / 210.0 + seed * 2.0 + vec2(t * 0.012, -t * 0.009));
	float k = 1.0 - clamp(t / grow, 0.0, 1.0);
	float open = 1.0 - k * k * k;
	// 둥근 혀처럼 늘어진 가장자리
	float lobes = 0.55 * sin(a * 5.0 + seed * 11.0) + 0.30 * sin(a * 9.0 + seed * 23.0) + 0.15 * sin(a * 14.0 + seed * 5.0);
	float soft = textureLod(noise_tex, fract(p / 620.0 + seed), 4.0).r; // 뭉근한 굽이 (잘게 뜯긴 가장자리가 아니라 흘러 늘어진 가장자리)
	float w = mix(hit * 0.6, reach, open) + lobes * 22.0 * open + (soft - 0.5) * 50.0 - dry_k * dry_k * 130.0 - r; // 가장자리에서 안쪽 px
	float left_k = 1.0 - smoothstep(0.35, 1.0, dry_k);
	float on = smoothstep(0.0, 4.0, w) * left_k;
	// 바닥 그늘: 두께가 있어 보이게 아래쪽으로 조금 비어져 나온다
	float under = smoothstep(-16.0, 2.0, w + p.y / max(r, 1.0) * 7.0) * left_k;
	vec4 o = over(vec4(0.0), ink_col.rgb, under * 0.38);
	// 몸: 가장자리 얇은 데는 밝고 가운데는 짙은 꿀, 비치는 땅이 조금 남는다
	float deep_k = smoothstep(10.0, 150.0, w) * (0.55 + 0.45 * smoothstep(0.35, 0.65, m));
	o = over(o, mix(body_col.rgb, deep_col.rgb, deep_k), on * mix(0.72, 0.84, deep_k));
	// 느린 결: 엉겨 흐르는 줄
	float fold = abs(fract(g * 3.2 + m * 1.4) - 0.5) * 2.0;
	o = over(o, core_col.rgb, on * smoothstep(0.86, 0.99, fold) * 0.26);
	// 도톰한 턱: 안쪽 밝은 띠 + 위에서 받는 빛
	float lip = smoothstep(1.0, 5.0, w) * (1.0 - smoothstep(9.0, 20.0, w));
	o = over(o, core_col.rgb, lip * left_k * 0.7);
	float lit = clamp(-p.y / max(r, 1.0) * 0.7 + 0.35, 0.0, 1.0);
	o = over(o, hot_col.rgb, smoothstep(3.0, 6.0, w) * (1.0 - smoothstep(7.0, 12.0, w)) * lit * left_k * 0.9);
	// 번들거리는 빛 몇 점
	float gloss = smoothstep(0.70, 0.76, g) * smoothstep(26.0, 60.0, w);
	o = over(o, hot_col.rgb, gloss * on * 0.35);
	o = over(o, ink_col.rgb, smoothstep(-2.5, 0.0, w) * (1.0 - smoothstep(0.5, 3.0, w)) * left_k * 0.55);
	COLOR = o;
}
