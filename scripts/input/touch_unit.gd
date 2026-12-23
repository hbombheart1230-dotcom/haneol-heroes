class_name TouchUnit
extends RefCounted
## 손가락 거리 단위: 화면이 달라도 같은 mm를 같은 값으로 재게 (손맛 연구 12-23).
## 손짓 문턱은 모두 '전화기 화면의 뷰포트 px' (720px = 가로 약 65mm, 11.1px/mm: S20 64.6mm, 폴드 7 바깥 65.0mm).
## 폴드 안쪽처럼 네모에 가까운 화면은 뷰포트 높이 1280px이 약 151mm라 8.5px/mm — 같은 문턱이 30% 더 먼 거리였다 (70px = 6.3 → 8.2mm).
##
## 화면 모양(가로/세로)만 본다. Godot의 screen_get_dpi는 안드로이드 densityDpi(글자 크기 설정값)라 진짜 px/mm가 아니고
## (S20·폴드에서 최대 14% 어긋남) 사용자가 화면 확대를 바꾸면 달라진다. 전화기 모양이면 늘 1 = 지금까지와 똑같다.

## 이보다 네모난 화면 (가로/세로)이면 펼친 화면으로 본다. 전화기는 0.43~0.56, 폴드 안쪽 0.90.
const WIDE_ASPECT := 0.7
## 펼친 화면의 px/mm ÷ 전화기의 px/mm (폴드 7 안쪽 8.49 / 11.15).
const WIDE_UNIT := 0.76


## 손가락 px를 이 값으로 나누면 전화기 px이 된다.
static func of(visible: Vector2) -> float:
	return WIDE_UNIT if visible.y > 0.0 and visible.x / visible.y > WIDE_ASPECT else 1.0
