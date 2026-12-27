shader_type canvas_item;
// 먹 번지듯 넓어지는 새 바닥 (FloorSpread): from_at에서 reach_px까지 덮고, 끝은 잡음으로 들쭉날쭉한 젖은 먹 띠.
// 색 보정은 굳은 뒤의 바닥 (floor_grade)과 같은 식이라 끝날 때 색이 튀지 않는다. 텍스처 읽기는 바닥 + 결 + 잡음 둘.
#include "floor_grade.gdshaderinc"

uniform bool graded = true;  // 색 보정이 없는 전장은 그림 그대로
uniform sampler2D noise_tex : filter_linear, repeat_enable, hint_default_white;
uniform vec2 from_at = vec2(0.0);  // 번지기 시작한 곳 (월드 px)
uniform float reach_px = 0.0;
uniform vec2 rect_at = vec2(0.0);  // 바닥 사각의 왼쪽 위 (월드 px)
uniform float tile_px = 768.0;  // UV 1의 크기

const vec3 WET = vec3(0.045, 0.04, 0.05);

void fragment() {
	vec4 c = COLOR;  // 여기 COLOR에는 그림이 이미 곱해져 있다. floor_grade는 한 번 더 곱하므로 (바닥 값이 그것에 맞춰져 있다) 똑같이
	if (graded) {
		c = graded_floor(texture(TEXTURE, UV) * COLOR, UV);
	}
	vec2 at = rect_at + UV * tile_px;
	float big = texture(noise_tex, at / 1500.0).r - 0.5;
	float small = texture(noise_tex, at.yx / 310.0).r - 0.5;
	float in_px = reach_px - length((at - from_at) * vec2(1.0, 1.25)) + (big * 460.0 + small * 120.0) * smoothstep(0.0, 200.0, reach_px);
	c.a *= smoothstep(0.0, 26.0, in_px) * step(0.5, reach_px);
	c.rgb = mix(WET, c.rgb, 0.2 + 0.8 * smoothstep(10.0, 210.0 + small * 160.0, in_px));  // 번진 끝은 젖은 먹, 안으로 갈수록 마른 바닥
	COLOR = c;
}
