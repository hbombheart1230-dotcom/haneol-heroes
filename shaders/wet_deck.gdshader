shader_type canvas_item;
// 넓은 미끄러운 바닥 (WetDeck 12-23, 27): 물마루가 띠를 훑고 지나가고, 얇은 물이 양옆으로 번져 번들거리다 마른다. 마른 자리는 비워 둔다.
// UV = 바닥 안 자리(px): x = 띠를 따라, y = 띠 가운데에서 옆으로. 네모 하나, 그리기 한 번, 꼭짓점은 처음 한 번만.
#include "res://shaders/flow_common.gdshaderinc"

uniform float t = 0.0;
uniform float len = 1000.0;
uniform float band = 120.0;    // 맞는 띠의 반 폭
uniform float wide = 330.0;    // 다 번졌을 때의 반 폭
uniform float sweep = 0.25;    // 물마루가 끝까지 가는 초
uniform float spread = 0.35;   // 옆으로 번지는 초
uniform float dry_k = 0.0;     // 마른 정도 (0 젖음, 1 다 마름)
uniform vec3 dry_a = vec3(0.0, 0.0, 0.0);  // 마른 자리: 가운데 px, 반지름 (0 = 없음)
uniform vec3 dry_b = vec3(0.0, 0.0, 0.0);
uniform vec3 dry_c = vec3(0.0, 0.0, 0.0);

float spot(vec2 p, vec3 s, float rough) {
	return s.z <= 0.0 ? 1000.0 : length(p - s.xy) - s.z + rough;
}

void fragment() {
	vec2 p = UV;
	float big = n(p / 900.0 + seed);
	float fine = n(vec2(p.x / 300.0 - t * 0.12, p.y / 190.0) + seed * 1.7);
	float front = len * clamp(t / sweep, 0.0, 1.0) + 40.0;
	float age = max(t - p.x / len * sweep, 0.0);
	float open = smoothstep(0.0, 1.0, clamp(age / spread, 0.0, 1.0));
	// 물이 닿은 곳: 양수면 안쪽
	float side = mix(band, wide, open) - abs(p.y) + (big - 0.5) * 90.0 * open - 8.0;
	float d = min(side, min(front - p.x, min(p.x + 30.0, len - p.x) + (big - 0.5) * 60.0));
	float spots = min(spot(p, dry_a, (fine - 0.5) * 30.0), min(spot(p, dry_b, (fine - 0.5) * 30.0), spot(p, dry_c, (fine - 0.5) * 30.0)));
	float w = min(d, mix(1000.0, spots, open));
	float wet = smoothstep(0.0, 8.0, w) * smoothstep(dry_k * 1.25 - 0.25, dry_k * 1.25, big * 0.6 + fine * 0.4 + 0.02);

	// 얇은 물: 갑판이 비치고, 결을 따라 빛줄기가 흐른다
	vec4 o = over(vec4(0.0), mix(deep_col.rgb, body_col.rgb, smoothstep(0.3, 0.7, big)), wet * 0.5);
	float line = 1.0 - abs(fine * 2.0 - 1.0);
	o = over(o, core_col.rgb, wet * smoothstep(0.86, 0.99, line) * 0.5);
	// 가장자리: 가는 먹 선 안쪽에 밝은 물거품 선
	float rim = smoothstep(0.0, 5.0, w) * (1.0 - smoothstep(5.0, 11.0, w));
	float foam = smoothstep(8.0, 13.0, w) * (1.0 - smoothstep(15.0, 26.0, w)) * smoothstep(0.3, 0.55, fine + 0.12);
	o = over(o, ink_col.rgb, rim * wet * 0.55);
	o = over(o, hot_col.rgb, foam * wet * 0.85);
	// 마른 자리: 젖은 갑판보다 밝은 마른 나무
	float plank = (1.0 - smoothstep(-22.0, -4.0, spots)) * open * step(0.0, d) * (1.0 - dry_k);
	o = over(o, ash_light.rgb, plank * 0.2);

	// 지나가는 물마루: 앞은 흰 거품, 뒤는 짙은 몸
	float back = front - p.x;
	float crest = (1.0 - smoothstep(60.0, 230.0, back + (fine - 0.5) * 90.0)) * smoothstep(0.0, 14.0, back + (fine - 0.5) * 46.0) * (1.0 - smoothstep(band - 16.0, band, abs(p.y) + (big - 0.5) * 22.0));
	crest *= 1.0 - smoothstep(sweep, sweep + 0.22, t);
	float head = 1.0 - smoothstep(18.0, 74.0, back + (fine - 0.5) * 70.0);
	vec3 c = mix(mix(deep_col.rgb, body_col.rgb, fine), core_col.rgb, smoothstep(0.62, 0.9, line) * 0.7);
	o = over(o, mix(c, hot_col.rgb, head), crest * 0.95);
	COLOR = o;
}
