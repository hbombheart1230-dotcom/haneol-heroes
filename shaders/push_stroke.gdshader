shader_type canvas_item;
// 앞으로 미는 한 획 (30, PushStrokeFx): 뱃머리 물결처럼 휜 앞날 하나가 밝게 밀고 나가고, 뒤로 붓결이 짧게 끌린다. 멎으면 뒤쪽부터 마른다.
// at.x = 몸에서 앞으로 (px), at.y = 띠 가운데에서 옆으로 (px).
#include "res://shaders/flow_common.gdshaderinc"

uniform float head = 1.0;   // 앞날이 간 몫
uniform float burn = 0.0;   // 마른 몫 (몸 쪽부터)
uniform float len = 300.0;
uniform float band_w = 120.0;
uniform float bow = 0.5;    // 두 끝이 뒤로 젖혀진 정도 (띠 폭의 몫)
uniform float depth = 0.95; // 붓결의 깊이 (띠 폭의 몫)
uniform float edge_px = 11.0;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float v = at.y / (band_w * 0.5);
	float av = min(abs(v), 1.0);
	float d = head * len - bow * band_w * pow(av, 1.8) - at.x;   // 이 줄의 앞날에서 뒤로 (px)
	float taper = pow(max(1.0 - v * v, 0.0), 0.3);
	float x = at.x / band_w;
	float st = n(vec2(x * 0.045 + seed, v * 0.30 + seed * 2.0));       // 굵은 가닥 (앞뒤로 길게)
	float fi = n(vec2(x * 0.030 + seed * 4.0, v * 0.90 + seed));       // 가는 털
	float q = d / (band_w * depth * taper + 1.0);
	float f = 1.0 - q + (st - 0.5) * 3.4 * smoothstep(0.0, 0.8, q) + (fi - 0.5) * 1.3 - 2.0 * step(3.2, q);
	float keep = st * 0.6 + fi * 0.4 + 0.05 - (burn * 1.7 - 0.5 * (1.0 - clamp(q * 0.5, 0.0, 1.0)) - 0.35 * (1.0 - av));
	float al = smoothstep(0.0, 0.18, f) * smoothstep(0.0, 0.10, keep) * step(0.0, d);
	al *= 1.0 - 0.75 * smoothstep(0.25, 2.2, q);
	float side = 1.0 - smoothstep(0.84, 0.99, av + (fi - 0.5) * 0.16);  // 두 옆이 자로 자른 듯 끊기지 않게
	al *= side;
	float tone = 0.8 - smoothstep(0.0, 0.75, q) + (fi - 0.5) * 0.8 + (st - 0.5) * 0.5;
	vec3 c = mix(deep_col.rgb, body_col.rgb, smoothstep(0.0, 0.35, tone));
	c = mix(c, core_col.rgb, smoothstep(0.42, 0.75, tone));
	// 앞날: 두 끝으로 가늘어지는 밝은 줄, 바깥에 가는 먹 한 올
	float ew = max(edge_px * taper * (0.7 + 0.6 * st), 0.01);
	float line = (1.0 - smoothstep(ew * 0.55, ew, abs(d - ew * 0.6))) * smoothstep(0.0, 0.12, keep + 0.2) * step(0.6, ew) * side;
	float rim = (1.0 - smoothstep(1.2, 2.6, abs(d + 1.4))) * taper * (1.0 - smoothstep(0.5, 1.0, burn + (fi - 0.5) * 0.5));
	vec4 o = vec4(c, al);
	o = over(o, ink_col.rgb, rim * 0.8 * side);
	COLOR = over(o, hot_col.rgb, line);
}
