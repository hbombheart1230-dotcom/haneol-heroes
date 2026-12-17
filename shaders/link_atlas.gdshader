shader_type canvas_item;
// 사슬 고리 아틀라스 (kur_link_atlas.png: 왼쪽 반 = 납작한 고리, 오른쪽 반 = 옆면). INSTANCE_CUSTOM.x = 0 또는 1로 반쪽을 고른다.
// MultiMesh 한 번에 모든 고리를 그리기 위해 (ChainLinks).

void vertex() {
	UV = vec2(UV.x * 0.5 + INSTANCE_CUSTOM.x * 0.5, UV.y);
}
