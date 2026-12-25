shader_type canvas_item;
// 울돌목 소용돌이 (EventArt, 31): 물살의 팔 셋이 안으로 감겨 들며 가운데가 깊게 꺼진다. 둘레는 고리가 아니라 물살 끝이 들고 나는 선. 끝나면 바깥부터 눈으로 빨려 없어진다.
// UV = 가운데에서 px, run = 돈 라디안. 그리기 한 번.
#include "res://shaders/flow_common.gdshaderinc"

uniform vec2 half_px = vec2(300.0, 200.0);  // 맞는 넓이의 절반
uniform vec2 way = vec2(0.0, 1.0);
uniform float run = 0.0;   // 흐른 px (소용돌이는 라디안)
uniform float grow = 0.0;  // 예고 0 → 1
uniform float hit = 0.0;   // 쳤다
uniform float gone = 0.0;  // 꼬리부터 걷힘 0 → 1

void fragment() {
	vec2 p = UV / half_px.x;
	float r = length(p);
	float lr = log(max(r, 0.03));
	float th = atan(p.y, p.x + 0.00001);
	float tw = -(2.2 * lr + run);
	vec2 u = mat2(vec2(cos(tw), -sin(tw)), vec2(sin(tw), cos(tw))) * p;  // 함께 감기는 무늬
	float rough = n(u * 0.30 + seed);
	float fine = n(u * 0.95 + seed * 3.0);
	float arm = cos(3.0 * th + 6.6 * lr + 3.0 * run + (rough - 0.5) * 3.2);
	float arm2 = cos(5.0 * th + 11.0 * lr + 5.0 * run + (fine - 0.5) * 3.0);
	float lim = clamp(0.965 + 0.055 * arm + (rough - 0.5) * 0.14, 0.90, 1.045);
	lim = mix(lim, 0.05, smoothstep(0.0, 1.0, gone + 0.12 * arm * gone * (1.0 - gone) * 4.0));  // 바깥 물살부터 빨려 든다
	float cover = 1.0 - smoothstep(lim - 0.05, lim, r);
	float power = mix(0.55 + 0.45 * grow, 1.0, hit);
	float deepen = (1.0 - smoothstep(0.12, 0.95, r + 0.10 * arm)) * mix(0.35, 1.0, max(grow, hit));
	vec3 c = mix(body_col.rgb, deep_col.rgb, deepen);
	float eye = 1.0 - smoothstep(0.08, 0.30, r + 0.05 * arm);
	c = mix(c, ink_col.rgb, eye * mix(0.3, 0.92, max(grow, hit)));
	float foam = smoothstep(0.55, 0.95, arm) * smoothstep(0.30, 0.55, fine);
	float line = smoothstep(0.72, 0.98, arm2) * smoothstep(0.42, 0.62, rough);
	float out_w = smoothstep(0.10, 0.34, r);
	c = mix(c, core_col.rgb, max(foam * 0.9, line * 0.55) * out_w);
	c = mix(c, hot_col.rgb, foam * smoothstep(0.50, 0.68, fine) * out_w);
	float lip = smoothstep(lim - 0.16, lim - 0.06, r) * smoothstep(-0.1, 0.7, arm);  // 물살 끝의 거품
	c = mix(c, hot_col.rgb, lip * smoothstep(0.35, 0.6, fine) * 0.85);
	float show = smoothstep(0.0, 0.18, grow + hit);
	COLOR = vec4(c, cover * show * mix(0.62, 0.90, max(power * grow, hit)));
}
