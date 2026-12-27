shader_type canvas_item;
// 울돌목 물살 (LaneCurrentFx, 33): 소용돌이(event_whirl)의 물빛·거품을 풀어 옆으로 달리게 한 띠. 물살 가닥이 서로 꼬이며 흐르고, 둘레는 물결 끝이 들고 난다.
// UV = 줄 가운데에서 px, run = 흐른 px, gone = 뒤쪽 끝부터 빠짐 0 → 1. 그리기 한 번.
#include "res://shaders/flow_common.gdshaderinc"

uniform vec2 half_px = vec2(800.0, 70.0);
uniform float run = 0.0;
uniform float gone = 0.0;

void fragment() {
	vec2 p = UV;
	float x = p.x - run;
	float v = p.y / half_px.y;
	float bend = (n(vec2(x * 0.00055, 0.31 + seed)) - 0.5) * 1.5 + (n(vec2(x * 0.0016, 0.77 + v * 0.05)) - 0.5) * 0.6;  // 물길이 굽이친다
	float y = v + bend;
	vec2 u = vec2(x * 0.0011 + y * 0.05, y * 0.17 + seed);
	float rough = n(u);
	float fine = n(u * vec2(2.7, 2.3) + 0.4);
	float arm = cos(4.2 * y + x * 0.011 + (rough - 0.5) * 7.0);          // 굵은 가닥
	float arm2 = cos(9.0 * y - x * 0.017 + (fine - 0.5) * 6.0);          // 거슬러 꼬이는 잔 가닥
	float wave = n(vec2(x * 0.0021, 0.13 + step(0.0, v) * 0.5 + seed)) - 0.5;
	float lim = clamp(half_px.y + 26.0 * wave + 6.0 * arm, half_px.y - 14.0, half_px.y + 10.0);
	float cover = 1.0 - smoothstep(lim - 5.0, lim, abs(p.y));
	float along = p.x / half_px.x * 0.5 + 0.5;
	float tail = mix(-0.30, 1.30, gone) + (rough - 0.5) * 0.5 + 0.06 * arm;  // 뒤(왼쪽)부터 빠진다
	cover *= smoothstep(tail - 0.10, tail + 0.10, along);
	float ends = (half_px.x - abs(p.x)) / 90.0 - (fine - 0.3) * 1.2;
	cover *= smoothstep(0.0, 0.5, ends);
	float deepen = (1.0 - smoothstep(0.1, 0.9, abs(v) + 0.2 * arm)) * 0.85;
	vec3 c = mix(body_col.rgb, deep_col.rgb, deepen);
	float foam = smoothstep(0.50, 0.95, arm) * smoothstep(0.34, 0.58, fine);
	float line = smoothstep(0.70, 0.98, arm2) * smoothstep(0.42, 0.62, rough);
	c = mix(c, core_col.rgb, max(foam * 0.9, line * 0.6));
	c = mix(c, hot_col.rgb, foam * smoothstep(0.50, 0.66, fine));
	float lip = smoothstep(lim - 17.0, lim - 6.0, abs(p.y)) * smoothstep(0.30, 0.55, fine);  // 물살 끝의 거품
	c = mix(c, hot_col.rgb, lip * 0.85);
	COLOR = vec4(c, cover * 0.90);
}
