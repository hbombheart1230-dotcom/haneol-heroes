shader_type canvas_item;
// 울돌목 물살 (LaneCurrentFx, 33): 소용돌이(event_whirl)의 물빛·거품을 풀어 옆으로 달리게 한 띠. 물살 가닥이 서로 꼬이며 흐르고, 둘레는 물결 끝이 들고 난다.
// UV = 줄 가운데에서 px, run = 흐른 px, tail = 빠져나가는 꼬리의 자리 px. 그리기 한 번.
#include "res://shaders/flow_common.gdshaderinc"

uniform vec2 half_px = vec2(800.0, 70.0);
uniform float run = 0.0;
uniform float tail = -99999.0;
uniform float head = 99999.0;  // 앞머리 물마루의 자리 (px)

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
	float up = step(0.0, v) * 0.5;
	float roll = n(vec2(x * 0.0019, 0.13 + up + seed)) - 0.5;      // 큰 물굽이
	float tip = n(vec2(x * 0.0065 - abs(p.y) * 0.004, 0.37 + up + seed));  // 뒤로 눕는 물결 끝
	float lim = half_px.y - 7.0 + 58.0 * roll + 30.0 * (tip - 0.5) + 6.0 * arm;
	lim = clamp(lim, half_px.y - 26.0, half_px.y + 12.0);
	float back = head - p.x - 46.0 * (n(vec2(p.y * 0.006, run * 0.0006 + seed)) - 0.5) - 26.0 * v * v;  // 앞머리에서 뒤로 px
	float crest = smoothstep(-6.0, 10.0, back) * (1.0 - smoothstep(40.0, 190.0, back));
	lim += crest * (10.0 + 44.0 * max(n(vec2(x * 0.012, 0.6 + up)) - 0.42, 0.0) * 2.0);  // 물마루는 띠 밖으로 튄다
	lim = min(lim, half_px.y + 44.0);
	float left_px = p.x - tail - 90.0 * (n(vec2(p.y * 0.009, run * 0.0004 + 0.21 + seed)) - 0.5);  // 꼬리에서 앞으로 px: 가닥마다 들쭉날쭉
	lim *= smoothstep(-20.0, 260.0, left_px);  // 꼬리는 가늘어지며 끌려간다
	float cover = (1.0 - smoothstep(lim - 5.0, lim, abs(p.y))) * smoothstep(0.0, 14.0, left_px);
	cover *= smoothstep(-4.0, 6.0, back);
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
	float spray = crest * smoothstep(0.36, 0.60, fine * 0.55 + n(p * 0.011 + seed) * 0.45 + 0.22 * (1.0 - smoothstep(0.0, 70.0, back)));
	c = mix(c, hot_col.rgb, spray);
	COLOR = vec4(c, cover * 0.90);
}
