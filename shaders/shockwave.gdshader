shader_type canvas_item;
// 맞는 순간 화면 일렁임 (12-16 사용자 고름 '라', ShockwaveFx): 사각 가운데에서 퍼지는 고리 자리의 화면 그림을 바깥으로 살짝 민다.
// 색은 더하지 않는다 (덮지 않고 비틀기만). progress 0→1, 고리가 퍼지며 약해진다.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float progress = 0.0;
uniform float strength = 0.012;
uniform float width = 0.18;

void fragment() {
	vec2 c = UV - vec2(0.5);
	float r = length(c) * 2.0;
	float ring = progress * 0.9 + 0.1;
	float band = 1.0 - smoothstep(0.0, width, abs(r - ring));
	float fade = (1.0 - progress) * (1.0 - smoothstep(0.85, 1.0, r));
	vec2 push = (r > 0.0001 ? c / (r * 0.5) : vec2(0.0)) * band * fade * strength;
	COLOR = vec4(texture(screen_tex, SCREEN_UV - push).rgb, 1.0);
	COLOR.a = step(0.0001, band * fade);  // 고리 밖은 그리지 않는다
}
