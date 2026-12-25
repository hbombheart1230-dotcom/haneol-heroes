shader_type canvas_item;
// 종이에 비친 바닥 소품 (PaperPicture, FoldPaper 30): 소품 그림 밖은 비운다. 밝기는 종이 면의 정점 색.

void fragment() {
	vec2 in_box = step(vec2(0.004), UV) * step(UV, vec2(0.996));
	COLOR.a *= in_box.x * in_box.y * 0.92;
}
