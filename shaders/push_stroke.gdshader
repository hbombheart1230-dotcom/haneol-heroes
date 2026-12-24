shader_type canvas_item;
// 앞으로 미는 한 획 (30, PushStrokeFx): 둥근 앞날이 밝게 밀고 나가고, 뒤로 붓결이 갈라지며 끌린다. 멎으면 몸 쪽부터 마른다.
// at.x = 몸에서 앞으로 (px), at.y = 띠 가운데에서 옆으로 (px).
#include "res://shaders/flow_common.gdshaderinc"

uniform float head = 1.0;   // 앞날이 간 몫
uniform float burn = 0.0;   // 마른 몫 (몸 쪽부터)
uniform float len = 300.0;
uniform float band_w = 120.0;
uniform float bow = 0.42;   // 앞날이 둥근 정도 (띠 폭의 몫)
uniform float tail_k = 0.34;
uniform float edge_px = 8.0;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float v = at.y / (band_w * 0.5);
	float front = head * len - bow * band_w * v * v;  // 이 줄에서 앞날의 자리
	float d = front - at.x;                           // 앞날에서 뒤로 (px)
	float s = clamp(at.x / len, 0.0, 1.0);
	float wide = mix(tail_k, 1.0, smoothstep(0.0, 0.7, s));
	float e = abs(v) / wide;
	float x = at.x / band_w;
	float st = n(vec2(x * 0.045 + seed, v * 0.42 + seed * 2.0));       // 굵은 가닥 (앞뒤로 길게)
	float fi = n(vec2(x * 0.030 + seed * 4.0, v * 1.15 + seed));       // 가는 털
	float back = d / (len * 0.95);
	float f = 0.82 - back * 1.0 + (st - 0.5) * 2.2 + (fi - 0.5) * 1.5 - smoothstep(0.62, 1.05, e) * 1.1;
	float keep = st * 0.6 + fi * 0.4 + 0.05 - (burn * 1.7 - 0.8 * s);
	float al = smoothstep(0.0, 0.16, f) * smoothstep(0.0, 0.10, keep) * step(0.0, d) * (1.0 - smoothstep(0.94, 1.02, e));
	al *= 1.0 - 0.55 * smoothstep(0.15, 0.95, back);
	float tone = 0.66 - 0.95 * smoothstep(0.0, 0.5, back) + (fi - 0.5) * 0.9 + (st - 0.5) * 0.5;
	vec3 c = mix(deep_col.rgb, body_col.rgb, smoothstep(0.0, 0.35, tone));
	c = mix(c, core_col.rgb, smoothstep(0.42, 0.75, tone));
	// 앞날: 옆으로 갈수록 가늘어지는 밝은 줄, 바깥에 가는 먹 한 올
	float taper = sqrt(max(1.0 - v * v, 0.0));
	float ew = max(edge_px * taper * (0.7 + 0.6 * st), 0.01);
	float line = (1.0 - smoothstep(ew * 0.55, ew, abs(d - ew * 0.6))) * smoothstep(0.0, 0.12, keep + 0.15) * step(0.8, ew);
	float rim = (1.0 - smoothstep(1.2, 2.6, abs(d + 1.4))) * taper * (1.0 - smoothstep(0.5, 1.0, burn + (fi - 0.5) * 0.5));
	vec4 o = vec4(c, al);
	o = over(o, ink_col.rgb, rim * 0.8);
	COLOR = over(o, hot_col.rgb, line);
}
