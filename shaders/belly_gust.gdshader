shader_type canvas_item;
// 배가 튕긴 바람 (BossFlingView, 27 오이당): 겨눈 부채꼴 안으로 곧은 바람 결이 몸에서 바깥으로 뻗는다. 고리 없이 결의 끝이 곧 판정의 끝.
// 튕긴 영웅 쪽 결은 날아간 데까지 길게 (hero = 각, 거리). UV = 대장 발에서의 px.
#include "res://shaders/flow_common.gdshaderinc"

uniform float t = 0.0;
uniform float aim = 1.57;
uniform float half_a = 1.0;
uniform float reach = 400.0;
uniform vec2 hero = vec2(0.0, 0.0);

float hash(float v) {
	return fract(sin(v * 12.71 + 3.7 + seed * 40.0) * 4375.85);
}

float turn(float a) {
	return mod(a + 3.14159, 6.28318) - 3.14159;
}

// 결 한 겹: 덮임(먹 몫 x, 몸 몫 y), 끝 쪽 몫 z.
vec3 layer(float r, float a, float cells, float q) {
	float z = (a / half_a * 0.5 + 0.5) * cells + q;
	float c = floor(z);
	float h = hash(c + q * 17.0);
	float mid = (c + 0.5 - q) / cells * 2.0 - 1.0;
	float near = hero.y > 1.0 ? 1.0 - smoothstep(0.10, 0.17, abs(turn(mid * half_a + aim - hero.x))) : 0.0;
	float far = mix(reach * (0.72 + 0.28 * h), hero.y * (0.86 + 0.14 * h), near);
	float u = clamp((t - 0.06 * hash(c + 5.0)) / mix(0.16, 0.34, near), 0.0, 1.0);
	float front = far * (1.0 - (1.0 - u) * (1.0 - u));
	float back = mix(reach * 0.22, far, pow(clamp((t - 0.05) / mix(0.34, 0.44, near), 0.0, 1.0), 1.5));
	float along = clamp((r - back) / max(front - back, 1.0), 0.0, 1.0);
	float dist = abs(fract(z) - 0.5 - (hash(c + 2.0) - 0.5) * 0.4) / cells * 2.0 * half_a * r;
	float wide = (3.0 + 7.0 * h) * smoothstep(0.0, 0.55, along) * (1.0 - pow(along, 6.0)) * step(back, r) * step(r, front) * step(0.15, h);
	float hair = 0.55 + 0.9 * n(vec2(r / 900.0 + h, dist / 26.0 + h * 3.0));
	return vec3((1.0 - smoothstep(wide, wide + 2.2, dist)) * step(0.4, wide), (1.0 - smoothstep(wide * 0.55, wide * 0.8 + 0.8, dist)) * step(0.4, wide) * hair, along);
}

void fragment() {
	float r = length(UV);
	float a = turn(atan(UV.y, UV.x) - aim);
	vec3 l = layer(r, a, 17.0, 0.0);
	vec3 s = layer(r, a, 29.0, 0.37);
	float left_k = 1.0 - smoothstep(0.3, 0.5, t);
	vec4 o = over(vec4(0.0), ash_dark.rgb, max(l.x, s.x) * 0.45);
	o = over(o, mix(core_col.rgb, hot_col.rgb, s.z), min(s.y, 1.0) * 0.65);
	o = over(o, mix(body_col.rgb, hot_col.rgb, smoothstep(0.1, 0.7, l.z)), min(l.y, 1.0) * 0.92);
	COLOR = vec4(o.rgb, o.a * step(abs(a), half_a) * left_k);
}
