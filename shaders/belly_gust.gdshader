shader_type canvas_item;
// 배가 튕긴 바람 (BossFlingView, 27 오이당): 겨눈 부채꼴 안으로 바람 줄기가 몸에서 바깥으로 뻗는다. 고리 없이 줄기의 끝이 곧 판정의 끝.
// UV = 대장 발에서의 px.
#include "res://shaders/flow_common.gdshaderinc"

uniform float t = 0.0;
uniform float aim = 1.57;
uniform float half_a = 1.0;
uniform float reach = 400.0;

float hash(float v) {
	return fract(sin(v * 12.71 + 3.7 + seed * 40.0) * 4375.85);
}

void fragment() {
	vec2 p = UV;
	float r = length(p);
	float a = mod(atan(p.y, p.x) - aim + 3.14159, 6.28318) - 3.14159;
	float cells = 15.0;
	float z = (a / half_a * 0.5 + 0.5) * cells;
	float c = floor(z);
	float h = hash(c);
	float inside = step(abs(a), half_a);
	float u = clamp((t - 0.05 * h) / 0.2, 0.0, 1.0);
	float front = reach * (0.82 + 0.18 * hash(c + 9.0)) * (1.0 - pow(1.0 - u, 3.0));
	float back = reach * (0.2 + 0.15 * h) + (front - reach * 0.2) * smoothstep(0.1, 0.42, t);
	float along = clamp((r - back) / max(front - back, 1.0), 0.0, 1.0);
	float g = n(vec2(r / 420.0 - t * 1.5, c * 0.13 + seed));
	float dist = abs(fract(z) - 0.5 + (g - 0.5) * 0.35) / cells * 2.0 * half_a * r;
	float wide = (5.0 + 13.0 * h) * pow(along, 0.7) * (1.0 - smoothstep(0.88, 1.0, along)) * step(back, r) * step(r, front);
	float ink = 1.0 - smoothstep(wide * 0.75, wide + 1.5, dist);
	float mid = 1.0 - smoothstep(wide * 0.45, wide * 0.6 + 1.0, dist);
	float left_k = 1.0 - smoothstep(0.24, 0.46, t);
	vec4 o = over(vec4(0.0), deep_col.rgb, ink * 0.85 * step(0.5, wide));
	o = over(o, mix(body_col.rgb, core_col.rgb, along), mid * step(0.5, wide));
	COLOR = vec4(o.rgb, o.a * inside * left_k);
}
