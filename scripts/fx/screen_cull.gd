class_name ScreenCull
extends RefCounted
## 탄이 화면 끝까지 가게 (사용자 시험판 6 "화살·총알이 화면 끝까지", 하데스 비교 build/plan/morning/hades_move_2026-11-30.md):
## 정한 거리·시간이 다 돼도 화면 안에 있으면 계속 난다. 카메라가 없으면(시뮬·시험) 화면을 모르니 늘 '밖' = 예전 그대로.

## 넉넉히: 정한 거리·시간의 이 배를 넘으면 화면 안이어도 사라진다 (아주 넓은 화면·카메라 오류 대비).
const HARD_CAP := 4.0


## p(월드 좌표)가 지금 화면 + margin(px) 안인가. 카메라가 없으면 거짓.
static func on_screen(node: CanvasItem, p: Vector2, margin: float) -> bool:
	if node == null or not node.is_inside_tree():
		return false
	var vp := node.get_viewport()
	if vp == null or vp.get_camera_2d() == null:
		return false
	var view := vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()
	return view.grow(margin).has_point(p)


## 다 날았는가: 정한 몫(used/limit) 다 쓰고 화면 밖이거나, HARD_CAP배를 넘었을 때.
static func done(node: CanvasItem, p: Vector2, used: float, limit: float, to_edge: bool) -> bool:
	if used < limit:
		return false
	if not to_edge or used >= limit * HARD_CAP:
		return true
	return not on_screen(node, p, Feedback.feel_data().shot_edge_margin)
