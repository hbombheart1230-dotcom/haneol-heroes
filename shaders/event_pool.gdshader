shader_type canvas_item;
// 묵포도 먹물 웅덩이 (EventArt, 33): 포도송이가 터진 자리에 먹이 확 번졌다가 젖은 웅덩이로 남고, 끝나면 둘레부터 말라 든다.
// UV = 가운데에서 px, run = 흐른 초 × 빠르기, hit = 친 뒤 1, since = 먹이 떨어진 뒤 초 (맞기 0.1초 전부터), gone = 마름 0 → 1. 자리마다 그림이 다르게 VERTEX로 읽는다. 그리기 한 번.
#include "res://shaders/flow_common.gdshaderinc"

uniform vec2 half_px = vec2(120.0, 120.0);
uniform float run = 0.0;
uniform float hit = 0.0;
uniform float since = 0.0;
uniform float gone = 0.0;

varying flat vec2 mid;

void vertex() {
	mid = VERTEX - UV;
}

void fragment() {
	vec2 p = UV / half_px.x;
	vec2 salt = mid * 0.0031 + seed;
	float r = length(p);
	float th = atan(p.y, p.x + 0.00001);
	float lobes = 0.5 * sin(3.0 * th + salt.x * 9.0) + 0.3 * sin(5.0 * th - salt.y * 7.0) + 0.2 * sin(8.0 * th + salt.x * 4.0);
	float rag = n(p * 0.42 + salt) - 0.5;
	float go = 1.0 - exp(-since * 38.0);
	float lim = mix(0.35, 0.98 + 0.06 * lobes + 0.08 * rag, go);  // 맞는 자리를 꽉 채운다: 바깥 1.04, 안 0.88 — 둘레만 번진 먹
	lim = min(lim, 1.04) * (1.0 - 0.85 * smoothstep(0.0, 1.0, gone + 0.25 * rag));
	float cover = 1.0 - smoothstep(lim - 0.035, lim, r);
	for (int i = 0; i < 5; i++) {  // 둘레로 튄 방울 몇 (판 안에서만)
		float a = 6.2832 * (float(i) / 5.0 + 0.35 * fract(salt.x * 7.3 + float(i) * 0.618));
		float s = mix(0.035, 0.075, fract(salt.y * 5.1 + float(i) * 0.37));
		vec2 at = vec2(cos(a), sin(a)) * (1.0 - s) * go;
		cover = max(cover, 1.0 - smoothstep(s * 0.75, s, length(p - at) + 0.05 * rag + gone * 0.1));
	}
	vec2 q = p + vec2(n(p * 0.21 + run * 0.018 + salt), n(p * 0.21 - run * 0.015 + salt.yx)) * 0.9;  // 젖은 먹이 느리게 돈다
	float slow = soft_n(q * 0.30);  // 잔 결은 돌처럼 보인다 — 젖은 먹은 크게 돈다
	float fine = soft_n(q * 0.85 + 0.3);
	vec3 c = mix(deep_col.rgb, body_col.rgb, smoothstep(0.38, 0.66, slow));
	float sheen = smoothstep(0.62, 0.80, slow * 0.65 + fine * 0.35) * (1.0 - 0.6 * smoothstep(0.3, 1.0, gone));  // 젖은 빛
	c = mix(c, core_col.rgb, sheen * 0.45);
	c = mix(c, hot_col.rgb, smoothstep(0.78, 0.86, slow * 0.55 + fine * 0.45) * 0.35 * (1.0 - gone));
	c = mix(c, ink_col.rgb, smoothstep(lim - 0.16, lim - 0.03, r) * 0.75);  // 고인 둘레가 짙다
	float wet = mix(0.84, 0.70, smoothstep(0.0, 1.0, since));
	COLOR = vec4(c, cover * hit * wet * (1.0 - smoothstep(0.7, 1.0, gone)));
}
