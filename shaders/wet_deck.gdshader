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
	float m2 = 1.0 - abs(fract(m1 * 2.5 + seed) * 2.0 - 1.0);  // 같은 잡음에서 더 잔 결 (읽기는 두 번, 파도가 지나는 동안만 세 번: S20)
	float yk = min(abs(p.y) / band, 1.0);  // 띠 밖까지 휘면 옆으로 번진 물이 잘린다
	float front = (len + 260.0) * clamp(t / sweep, 0.0, 1.0) - yk * yk * 130.0 + (hair - 0.5) * 150.0;  // 혀처럼 가운데가 앞선다
	float age = max(t - p.x / len * sweep, 0.0);
	float roll_s = p.x + (p.y > 0.0 ? 137.0 : 0.0);
	float puff = clamp(0.56 + 0.34 * sin(roll_s * 0.0262 + 1.3 * sin(roll_s * 0.0071 + s6)) + 0.2 * sin(roll_s * 0.0117 + s6 * 1.7), 0.0, 1.0);  // 옆으로 쏟아지는 물도 혀처럼 들쭉날쭉 나간다 (고른 관이 안 되게)
	float laid = smoothstep(0.0, 1.0, clamp(age / spread, 0.0, 1.0));  // 얇은 물·마른 자리·쏟아지는 옆물 모두 판정과 같은 때
	// 물이 닿은 곳: 양수면 안쪽. 마를 때는 안으로 오그라들며 옅어진다
	float side = mix(band, wide, laid) - abs(p.y) + wob(p.x + p.y * 0.3) * laid - 12.0;  // 미끄러운 자리(WetDeck.half_at)와 같은 때
	float d = min(side, min(front - p.x, min(p.x + 30.0, len - p.x - 40.0) + wob(p.y)));
	float spots = min(spot(p, dry_a), min(spot(p, dry_b), spot(p, dry_c)));
	float w = min(d, mix(1000.0, spots, laid)) - dry_k * dry_k * 230.0;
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
	o = over(o, hot_col.rgb, foam * left_k * near * (t < sweep + spread + 0.1 ? smoothstep(0.55, 1.0, laid) : 1.0) * 0.9);  // 물이 쏟아지는 동안은 옆물의 거품이 가장자리다
	// 마른 자리: 널빤지가 조금 환하게
	o = over(o, ash_light.rgb, (1.0 - smoothstep(-24.0, -6.0, spots)) * laid * step(0.0, d) * (1.0 - dry_k) * 0.15);

	// 덮치는 물마루: 짙은 물몸이 뒤를 채우고, 앞끝에서 흰 마루가 말려 넘어간다. 지나간 자리는 양옆으로 말리며 쏟아진다
	if (t < sweep + spread + 0.1) {
		float lobe = abs(sin(p.y * 0.021 + 0.6 * sin(p.y * 0.009 + s6)));
		float tip = (len + 260.0) * clamp(t / sweep, 0.0, 1.0) - yk * yk * 120.0 - (1.0 - lobe * (2.0 - lobe)) * 26.0;
		float ahead = tip - p.x;
		float beside = mix(band, wide, laid) - abs(p.y) + wob(p.x + p.y * 0.3) * laid - 4.0 - (1.0 - puff) * (12.0 + 150.0 * laid * (1.0 - laid))
				- (1.0 - laid) * (16.0 + 11.0 * sin(p.x * 0.0195 - t * 11.0 + s6 + (p.y > 0.0 ? 2.1 : 0.0)) + 5.0 * sin(p.x * 0.047 - t * 17.0 + (p.y > 0.0 ? 4.0 : 0.0)));  // 달리는 동안 옆선이 일렁인다 (안으로만: 맞는 폭을 넘지 않게)
		bool lead = ahead < beside;
		float live = lead ? 1.0 - smoothstep(sweep, sweep + 0.12, t) : (1.0 - smoothstep(0.35, 1.0, laid)) * step(0.0, ahead);
		float high = lead ? 92.0 : mix(22.0, 90.0 + 50.0 * puff, smoothstep(0.0, 0.3, laid));  // 말린 마루의 폭 px
		float e = min(ahead, beside);
		float clear = smoothstep(-6.0, 6.0, spots) * smoothstep(0.0, 70.0, len - p.x - 40.0 + wob(p.y));  // 마른 자리는 덮지 않는다 · 바닥 끝에서 곧게 잘리지 않는다
		float deep_k = smoothstep(-2.0, 6.0, e) * (1.0 - smoothstep(180.0, 520.0, ahead + (hair - 0.5) * 220.0)) * smoothstep(-30.0, 40.0, p.x) * (1.0 - smoothstep(sweep, sweep + 0.4, t));  // 지나가면 얇은 물만 남는다
		float swell = 0.5 + 0.5 * cos((ahead + 24.0 * sin(p.y * 0.017 + s6) + t * 90.0) / 88.0 * 6.283);
		float curl = 1.0 - e / high;  // 0 물몸 → 1 넘어가는 끝
		float along2 = lead ? p.y + 26.0 * sin(p.y * 0.042) * curl * curl : roll_s + 30.0 * sin(roll_s * 0.0304) * curl * curl;
		// 물몸은 물마루와 나란한 긴 붓결, 마루는 넘어가는 쪽으로 감기는 결 (읽기 한 번으로 둘 다)
		float strand = tile(e > high ? vec2(p.y / 900.0 + 0.2, (ahead + 20.0 * sin(p.y * 0.02 + s6)) / 210.0) : vec2(along2 / 330.0 + 0.31, curl * 0.07 - t * 0.3), 2.4);
		vec3 water = mix(deep_col.rgb, body_col.rgb, clamp(0.1 + 0.45 * swell + 0.7 * (strand - 0.35), 0.0, 1.0));
		water = mix(water, core_col.rgb, 0.55 * smoothstep(0.7, 1.0, swell) * smoothstep(0.45, 0.85, strand));
		o = over(o, water, deep_k * clear * 0.92);
		vec3 roll = mix(deep_col.rgb, body_col.rgb, smoothstep(0.0, 0.3, curl));
		roll = mix(roll, core_col.rgb, smoothstep(0.25, 0.65, curl + 0.3 * (strand - 0.5)));
		roll = mix(roll, hot_col.rgb, smoothstep(0.52, 0.8, curl * 0.8 + strand * 0.34));
		float hug = lead ? 1.0 : smoothstep(0.05, 0.75, curl + 0.35 * (strand - 0.5)) * mix(0.55, 1.0, puff);  // 옆물은 안쪽으로 젖은 바닥에 녹아든다
		roll = mix(roll, body_col.rgb, 0.6 * smoothstep(0.88, 0.99, curl));  // 끝은 다시 그늘져 둥글다
		o = over(o, ink_col.rgb, live * smoothstep(-0.32 * high, 0.0, e) * (1.0 - step(0.0, e)) * near * clear * 0.45);  // 발치 그늘
		o = over(o, roll, live * smoothstep(0.0, 5.0, e) * smoothstep(0.0, 0.12, curl) * hug * near * clear * 0.97);
	}
	COLOR = o;
}
