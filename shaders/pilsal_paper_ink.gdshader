shader_type canvas_item;
render_mode unshaded;
// 종이에 그려진 먹 넝쿨과 끝의 테 (PilsalPaper): 면과 같은 셈으로 함께 휜다. 색과 붓 결은 꼭짓점 색 × 그림 그대로.

#include "res://shaders/pilsal_paper.gdshaderinc"

void vertex() {
	float a;
	int side;
	int i;
	vec2 on;
	vec2 code = VERTEX;
	VERTEX = fold_at(code, a, side, i, on);
	if (on.y > 0.97) {  // 끝의 테: 종이가 서도 가늘어지지 않게, 끝 줄에서 화면으로 같은 굵기
		vec2 edge = vec2(code.x, float(i) * 4.0 + 1.0);
		vec2 at = fold_at(edge, a, side, i, on);
		vec2 way = fold_at(edge + vec2(on.x > 0.0 ? -0.02 : 0.02, 0.0), a, side, i, on) - at;
		float n = length(way);
		VERTEX = at + (n > 0.001 ? vec2(-way.y, way.x) / n : vec2(0.0)) * (code.y - edge.y) * span.w;
	}
}
