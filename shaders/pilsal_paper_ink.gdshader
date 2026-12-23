shader_type canvas_item;
render_mode unshaded;
// 종이에 그려진 먹 넝쿨과 끝의 테 (PilsalPaper): 면과 같은 셈으로 함께 휜다. 색과 붓 결은 꼭짓점 색 × 그림 그대로.

#include "res://shaders/pilsal_paper.gdshaderinc"

void vertex() {
	float a;
	int side;
	int i;
	vec2 on;
	VERTEX = fold_at(VERTEX, a, side, i, on);
}
