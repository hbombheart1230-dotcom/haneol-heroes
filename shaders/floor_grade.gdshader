shader_type canvas_item;
// 바닥 그림 색 보정 (StageLook 또는 StageTheme.floor_value·floor_saturation).
// 순서: 채도 → 명도 배율 → 대비(pivot 기준) → 명암에 따라 어둠색·밝은색 물들이기.
// 기본값이면 원래 그림 그대로. 반복문 없음. 결 층(detail_tex, 회색 0.5 = 그대로)이 있으면 그림에 곱한다 (사진 재질의 결만).
#include "floor_grade.gdshaderinc"

// 앞 가림(PropOccluders): 지도와 같은 UV의 흑백 가림 틀 (흰색 = 그림 그대로). 지도 자체는 기본 흰색이라 그대로.
uniform sampler2D cut_mask : filter_linear, hint_default_white;
uniform bool use_cut = false;  // 지도 자체는 꺼 둠 (화면 가득 그리는 지도에 텍스처 읽기 하나 더 하지 않게)

void fragment() {
	vec4 c = graded_floor(texture(TEXTURE, UV) * COLOR, UV);
	if (use_cut) {
		c.a *= texture(cut_mask, UV).r;
	}
	COLOR = c;
}
