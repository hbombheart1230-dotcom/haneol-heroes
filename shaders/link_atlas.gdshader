shader_type canvas_item;
// 사슬 고리 아틀라스 (kur_link_atlas.png: 4×2 칸, 칸마다 고리 한 장 — 0 납작, 1 옆면, 2~7 각도·닳음·녹·휨 변형).
// INSTANCE_CUSTOM.x = 칸 번호. MultiMesh 한 번에 모든 고리를 그리기 위해 (ChainLinks).
uniform vec2 grid = vec2(4.0, 2.0);

void vertex() {
	float idx = INSTANCE_CUSTOM.x;
	vec2 cell = vec2(mod(idx, grid.x), floor(idx / grid.x));
	UV = (UV + cell) / grid;
}
