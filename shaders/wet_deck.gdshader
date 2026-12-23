shader_type canvas_item;
// 넓은 미끄러운 바닥 (WetDeck 12-23, 27): 물마루가 띠를 훑고 지나가고, 얇은 물이 양옆으로 번져 번들거리다 마른다. 마른 자리는 비워 둔다.
// UV = 바닥 안 자리(px): x = 띠를 따라, y = 띠 가운데에서 옆으로. 네모 하나, 그리기 한 번, 꼭짓점은 처음 한 번만.
#include "res://shaders/flow_common.gdshaderinc"

uniform float t = 0.0;
uniform float len = 1000.0;
uniform float band = 120.0;    // 맞는 띠의 반 폭
uniform float wide = 330.0;    // 다 번졌을 때의 반 폭
uniform float sweep = 0.34;    // 물마루가 끝까지 가는 초
uniform float spread = 0.4;   // 옆으로 번지는 초
uniform float dry_k = 0.0;     // 마른 정도 (0 젖음, 1 다 마름)
uniform vec3 dry_a = vec3(0.0, 0.0, 0.0);  // 마른 자리: 가운데 px, 반지름 (0 = 없음)
uniform vec3 dry_b = vec3(0.0, 0.0, 0.0);
uniform vec3 dry_c = vec3(0.0, 0.0, 0.0);

// 잡음을 이어 붙여 읽는다: 바닥이 넓어 자리 값이 1을 넘고, 1을 넘으면 끝 줄이 길게 늘어났다 (12-23 첫 영상). lod로 잔 결을 거른다.
float tile(vec2 p, float lod, float gain) {
	return clamp((textureLod(noise_tex, fract(p * 1.8), lod).r - 0.5) * gain + 0.5, 0.0, 1.0);
}

float spot(vec2 p, vec3 s) {
	return s.z <= 0.0 ? 1000.0 : length((p - s.xy) * vec2(0.86, 1.12)) - s.z;
}

void fragment() {
	vec2 p = UV;
	float big = tile(p / 900.0 + seed, 2.6, 2.2);  // 넓은 얼룩
	float edge = tile(p / 420.0 + seed * 2.3, 2.6, 2.2);  // 물 가장자리
	float hair = tile(vec2(p.x / 1500.0 - t * 0.05, p.y / 170.0) + seed * 1.7, 0.0, 1.7);  // 띠를 따라 흐르는 붓결
	float rough = (big - 0.5) * 90.0 + (edge - 0.5) * 50.0;
	float yk = min(abs(p.y) / band, 1.0);  // 띠 밖까지 휘면 옆으로 번진 물이 잘린다
	float front = (len + 260.0) * clamp(t / sweep, 0.0, 1.0) - yk * yk * 130.0 + (hair - 0.5) * 150.0;  // 혀처럼 가운데가 앞선다
	float age = max(t - p.x / len * sweep, 0.0);
	float open = smoothstep(0.0, 1.0, clamp(age / spread, 0.0, 1.0));
	// 물이 닿은 곳: 양수면 안쪽
	float side = mix(band, wide, open) - abs(p.y) + rough * open - 10.0;
	float d = min(side, min(front - p.x, min(p.x + 30.0, len - p.x - 40.0) + rough));
	float spots = min(spot(p, dry_a), min(spot(p, dry_b), spot(p, dry_c))) + (edge - 0.5) * 60.0;
	float w = min(d, mix(1000.0, spots, open));
	float left_k = smoothstep(dry_k * 1.25 - 0.25, dry_k * 1.25, edge * 0.6 + hair * 0.4 + 0.02);
	float wet = smoothstep(0.0, 16.0, w) * left_k;

	// 얇은 물: 갑판이 비치고, 붓결을 따라 빛줄기가 흐른다
	float line = 1.0 - abs(hair * 2.0 - 1.0);
	vec4 o = over(vec4(0.0), mix(deep_col.rgb, body_col.rgb, 0.3 + 0.55 * smoothstep(0.25, 0.75, big)), wet * (0.5 + 0.18 * smoothstep(0.0, 70.0, w)));
	o = over(o, core_col.rgb, wet * smoothstep(0.72, 0.97, line) * mix(0.4, 0.8, big));
	// 가장자리: 가는 먹 안쪽에 끊어진 물거품
	float isle = 1.0 - smoothstep(20.0, 60.0, abs(spots));  // 마른 자리 둘레는 덜 끊겨 섬으로 읽힌다
	float broken = smoothstep(0.42 - 0.22 * isle, 0.66 - 0.22 * isle, edge * 0.45 + hair * 0.55);
	o = over(o, ink_col.rgb, smoothstep(0.0, 4.0, w) * (1.0 - smoothstep(4.0, 12.0, w)) * left_k * broken * 0.45);
	o = over(o, hot_col.rgb, smoothstep(7.0, 12.0, w) * (1.0 - smoothstep(13.0, 30.0, w)) * left_k * broken * 0.9);
	// 마른 자리: 젖은 갑판보다 밝은 마른 나무
	o = over(o, ash_light.rgb, (1.0 - smoothstep(-34.0, -6.0, spots)) * open * step(0.0, d) * (1.0 - dry_k) * 0.4);

	// 지나가는 물마루: 앞은 흰 거품이 붓끝처럼 갈라지고, 뒤는 짙은 몸
	float back = front - p.x;
	float crest = (1.0 - smoothstep(120.0, 330.0, back + (hair - 0.5) * 160.0)) * smoothstep(0.0, 10.0, back);
	crest *= (1.0 - smoothstep(band - 26.0, band, abs(p.y) + (big - 0.5) * 44.0)) * (1.0 - smoothstep(sweep, sweep + 0.22, t));
	vec3 c = mix(mix(deep_col.rgb, body_col.rgb, hair), core_col.rgb, smoothstep(0.6, 0.92, line) * 0.75);
	o = over(o, mix(c, hot_col.rgb, 1.0 - smoothstep(20.0, 150.0, back + (hair - 0.5) * 170.0)), crest * 0.96);
	COLOR = o;
}
