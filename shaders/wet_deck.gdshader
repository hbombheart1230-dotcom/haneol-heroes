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

// 잡음을 이어 붙여 읽는다: 바닥이 넓어 자리 값이 1을 넘고, 1을 넘으면 끝 줄이 길게 늘어났다 (12-23 첫 영상).
float tile(vec2 p, float gain) {
	return clamp((textureLod(noise_tex, fract(p * 1.8), 0.0).r - 0.5) * gain + 0.5, 0.0, 1.0);
}

float hash(float v) {
	return fract(sin(v * 12.71 + 3.7) * 4375.85);
}

// 가장자리의 부드러운 굴곡 (px): 잡음 그림으로 하면 네모난 조각이 생겨 물결 셋을 더한다.
float wob(float a) {
	float s = seed * 6.283;
	return 17.0 * sin(a / 83.0 + s) + 10.0 * sin(a / 37.0 + s * 2.3) + 5.0 * sin(a / 17.0 + s * 3.1);
}

float spot(vec2 p, vec3 s) {
	if (s.z <= 0.0) {
		return 1000.0;
	}
	vec2 q = p - s.xy;
	float a = atan(q.y, q.x);
	return length(q * vec2(0.92, 1.06)) - s.z + 8.0 * sin(a * 3.0 + s.x) + 4.0 * sin(a * 7.0 + s.x * 2.0) + 3.0 * sin(a * 12.0 + s.y);
}

void fragment() {
	vec2 p = UV;
	float s6 = seed * 6.283;
	float hair = tile(vec2(p.x / 1500.0 - t * 0.05, p.y / 170.0) + seed * 1.7, 1.7);  // 물마루의 붓결
	float m1 = tile(p / 520.0 + seed, 1.0);
	float m2 = 1.0 - abs(fract(m1 * 2.5 + seed) * 2.0 - 1.0);  // 같은 잡음에서 더 잔 결 (읽기는 모두 두 번: S20)
	float yk = min(abs(p.y) / band, 1.0);  // 띠 밖까지 휘면 옆으로 번진 물이 잘린다
	float front = (len + 260.0) * clamp(t / sweep, 0.0, 1.0) - yk * yk * 130.0 + (hair - 0.5) * 150.0;  // 혀처럼 가운데가 앞선다
	float age = max(t - p.x / len * sweep, 0.0);
	float open = smoothstep(0.0, 1.0, clamp(age / spread, 0.0, 1.0));
	// 물이 닿은 곳: 양수면 안쪽. 마를 때는 안으로 오그라들며 옅어진다
	float side = mix(band, wide, open) - abs(p.y) + wob(p.x + p.y * 0.3) * open - 12.0;
	float d = min(side, min(front - p.x, min(p.x + 30.0, len - p.x - 40.0) + wob(p.y)));
	float spots = min(spot(p, dry_a), min(spot(p, dry_b), spot(p, dry_c)));
	float w = min(d, mix(1000.0, spots, open)) - dry_k * dry_k * 230.0;
	float left_k = 1.0 - smoothstep(0.25, 1.0, dry_k);
	float wet = smoothstep(0.0, 10.0, w) * left_k;
	float near = smoothstep(20.0, 150.0, p.x);  // 대장 발밑에는 거품을 두르지 않는다

	// 얇은 물: 널빤지가 그대로 비친다 (물빛은 1/3만)
	vec4 o = over(vec4(0.0), mix(deep_col.rgb, body_col.rgb, 0.6), wet * (0.30 + 0.05 * smoothstep(0.0, 60.0, w)));
	// 번들거리는 빛 띠 하나가 천천히 지나간다
	float g = (p.x * 0.45 + p.y + 620.0 - t * 420.0 + 60.0 * sin(p.x / 210.0 + s6)) / 58.0;
	o = over(o, hot_col.rgb, wet * exp(-g * g) * (0.14 + 0.12 * hair));
	// 밀려가는 쪽으로 흐르는 긴 물결 줄 몇 가닥
	float yy = p.y + 30.0 * sin(p.x / 150.0 + p.y / 260.0 + s6) + 11.0 * sin(p.x / 58.0 + p.y / 190.0 + s6 * 2.0);
	float lane = floor(yy / 80.0);
	float r = hash(lane + seed * 13.0);
	float along = (p.x - t * 95.0 * (0.75 + 0.5 * r)) / (430.0 + 260.0 * r) + r * 7.0;
	float f = fract(along);
	float body_k = f < 0.62 ? sin(3.1416 * f / 0.62) : 0.0;
	float thick = 0.8 + 6.0 * body_k * (0.45 + 0.55 * r);
	float off = abs((fract(yy / 80.0) - 0.5) * 80.0 - (r - 0.5) * 26.0);
	float torn = smoothstep(0.38, 0.62, (0.2 + 0.62 * hair) * 0.75 + body_k * 0.28);
	o = over(o, hot_col.rgb, wet * (1.0 - smoothstep(thick * 0.55, thick, off)) * step(0.32, hash(lane * 3.3 + floor(along) * 17.7 + 1.0)) * smoothstep(0.0, 0.25, body_k) * torn * 0.72);
	// 가장자리: 굵기가 고르지 않은 흰 물거품 선, 바깥에 가는 그늘
	o = over(o, ink_col.rgb, smoothstep(-7.0, -1.0, w) * (1.0 - smoothstep(-1.0, 4.0, w)) * left_k * near * 0.3);
	float fw = 1.5 + 12.0 * smoothstep(0.42, 0.72, m1) * smoothstep(0.25, 0.6, m2);
	float foam = smoothstep(-1.0, 2.5, w) * (1.0 - smoothstep(fw, fw * 1.5 + 4.0, w + (hair - 0.5) * 9.0)) * smoothstep(0.30, 0.44, m1 * 0.6 + m2 * 0.4);
	o = over(o, hot_col.rgb, foam * left_k * near * 0.9);
	// 마른 자리: 널빤지가 조금 환하게
	o = over(o, ash_light.rgb, (1.0 - smoothstep(-24.0, -6.0, spots)) * open * step(0.0, d) * (1.0 - dry_k) * 0.15);

	// 지나가는 물마루: 앞은 흰 거품이 붓끝처럼 갈라진다
	float back = front - p.x;
	float crest = (1.0 - smoothstep(70.0, 230.0, back + (hair - 0.5) * 120.0)) * smoothstep(0.0, 10.0, back);
	crest *= (1.0 - smoothstep(band - 22.0, band, abs(p.y) + wob(p.x) * 0.6)) * (1.0 - smoothstep(sweep, sweep + 0.22, t));
	o = over(o, mix(mix(deep_col.rgb, core_col.rgb, hair), hot_col.rgb, 1.0 - smoothstep(20.0, 120.0, back + (hair - 0.5) * 150.0)), crest * 0.95);
	COLOR = o;
}
