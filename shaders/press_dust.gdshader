shader_type canvas_item;
// 눌린 발밑에서 양옆으로 밀려나는 이끼 먼지 (BossFlingView, 27 오이당): 납작한 붓결 여섯 줄이 바닥을 쓸며 나가다 끝이 말려 오르고 흩어진다.
// 왼쪽·오른쪽으로만 난다 (둥근 고리 아님). UV = 대장 발에서의 px. 네모 하나, 그리기 한 번.
#include "res://shaders/flow_common.gdshaderinc"

uniform float t = 0.0;
uniform float power = 1.0;
uniform float turn = 0.0;  // 몇 번째 누름 (줄마다 자리가 달라지게)

float hash(float v) {
	return fract(sin(v * 12.71 + 3.7 + seed * 40.0) * 4375.85);
}

void fragment() {
	float side = UV.x < 0.0 ? 0.0 : 1.0;
	float x = abs(UV.x);
	vec4 o = vec4(0.0);
	float gone = smoothstep(0.16, 0.55, t);
	for (int i = 0; i < 6; i++) {
		float q = float(i) + side * 7.0 + turn * 17.0;
		float h = hash(q);
		float u = clamp((t - 0.03 * hash(q + 3.0)) / 0.34, 0.0, 1.0);
		float ease = 1.0 - (1.0 - u) * (1.0 - u) * (1.0 - u);
		float from = 118.0 + 30.0 * h + 120.0 * ease * ease;
		float to = 126.0 + (150.0 + 130.0 * h) * ease * (0.5 + 0.5 * power);
		float k = clamp((x - from) / max(to - from, 1.0), 0.0, 1.0);
		float lane = -34.0 + 15.0 * float(i) + 8.0 * (h - 0.5);
		float y = lane - (26.0 + 40.0 * h) * k * k * ease * power - 5.0 * sin(k * 5.0 + h * 6.0);  // 끝이 말려 오른다
		float g = n(vec2(x / 330.0 - t * 0.9, UV.y / 90.0 + h));
		float wide = (12.0 + 15.0 * h) * (0.5 + 0.5 * power) * smoothstep(0.0, 0.25, k) * (1.0 - pow(k, 4.0)) * step(from, x) * step(x, to);
		float d = abs(UV.y - y) + (g - 0.5) * 14.0;
		float body = (1.0 - smoothstep(wide * 0.6, wide + 1.5, d)) * step(0.5, wide);
		float hair = smoothstep(gone * 0.9, gone * 0.9 + 0.25, g + 0.2);  // 털이 갈라지며 사라진다
		o = over(o, mix(ash_dark.rgb, deep_col.rgb, 0.4 * h), body * hair * 0.92);
		o = over(o, mix(ash_light.rgb, body_col.rgb, 0.35 * h), (1.0 - smoothstep(wide * 0.2, wide * 0.55 + 0.8, d + 1.5)) * step(1.0, wide) * hair * 0.9);
	}
	COLOR = vec4(o.rgb, o.a * (1.0 - smoothstep(0.4, 0.55, t)));
}
