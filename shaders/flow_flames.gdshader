shader_type canvas_item;
// 그림 없이 그리는 낮은 불길 (12-23, FlowFlames): 땅 위 불줄기 몇이 위로 날름거린다. UV.x = 줄기 길 (0~1), UV.y = 높이 (1 땅 → 0 끝).
// 꼭짓점 색: r = 줄기 씨, g = 줄기 길이 / 반지름 / 4. 줄기의 두 끝 = 판정 원의 끝. 그리기 한 번.
#include "res://shaders/flow_common.gdshaderinc"

uniform float t = 0.0;
uniform float life = 5.0;
uniform float rise = 0.5;   // 붙는 시간
uniform float fade = 0.8;   // 꺼지는 시간
uniform float speed = 1.0;
uniform float glow_a = 0.2;
varying vec4 vc;

void vertex() {
	vc = COLOR;
}

void fragment() {
	float sd = vc.r + seed;
	float lk = vc.g * 4.0;
	float x = UV.x * lk;
	float w = (1.0 - UV.y) * 1.8 - 0.25 - (soft_n(vec2(x * 0.45 + sd, sd)) - 0.5) * 0.65;  // 땅줄이 구불구불
	float on = smoothstep(0.0, rise, t - 0.15 * vc.r) * (1.0 - smoothstep(life - fade, life - 0.05, t));
	float env = smoothstep(0.0, 0.10, UV.x) * (1.0 - smoothstep(0.90, 1.0, UV.x)) * on;
	float fuel = env * (0.18 + 1.05 * smoothstep(0.30, 0.72, soft_n(vec2(x * 0.55 + sd, t * 0.16 * speed + sd))));
	float n1 = n(vec2(x * 0.62 + sd, w * 0.30 + t * 0.60 * speed + sd));
	float n2 = n(vec2(x * 1.5 + sd, w * 0.62 + t * speed));
	float f = fuel - max(w, 0.0) + ((n1 - 0.5) * 1.5 + (n2 - 0.5) * 0.7) * sqrt(clamp(w, 0.0, 1.0)) * 0.9;
	if (w < 0.0) {
		f = min(f, (w + 0.16) * 6.0 * fuel);
	}
	float heat = 0.20 + f * 0.80 - clamp(w, 0.0, 1.0) * 0.32 + (n2 - 0.5) * 0.5;
	vec3 c = mix(heat_col(heat), ink_col.rgb, (1.0 - smoothstep(0.02, 0.16, f)) * 0.5);
	float g = (w + 0.05) / 0.55;
	vec4 o = over(vec4(0.0), body_col.rgb, exp(-g * g) * env * glow_a);
	COLOR = over(o, c, smoothstep(0.0, 0.10, f) * step(0.02, UV.y));
}
