class_name AnswerView
extends RefCounted
## 필살 답 물체를 놓을 화면 여백 (모든 대장 공용, 한 곳에서 — 메인 12-24: 모용희 도장이 아래 기술 단추·내닫기 칸에 걸림).
## 몫은 화면 높이·너비에 대해: 위 HUD·안내 글, 아래 기술 단추와 내닫기 칸.

const SIDE := 54.0
const TOP := 0.2
const BOTTOM := 0.22


## 순수: 화면(월드 px)에서 여백을 뺀 안쪽.
static func inset(screen: Rect2) -> Rect2:
	return Rect2(screen.position + Vector2(SIDE, screen.size.y * TOP), screen.size - Vector2(SIDE * 2.0, screen.size.y * (TOP + BOTTOM)))


## 순수: 카메라가 더 못 내려가는 전장 끝까지 다가섰을 때도 단추에 안 걸리는 자리들 (limits = 카메라 한계, half = 화면 반).
static func reach_in(limits: Rect2, half: Vector2) -> Rect2:
	if limits.size.x <= half.x * 2.0 or limits.size.y <= half.y * 2.0 or limits.size.y > 1e6:
		return Rect2()
	var tall := half.y * 2.0
	return Rect2(limits.position + Vector2(SIDE, tall * TOP), limits.size - Vector2(SIDE * 2.0, tall * (TOP + BOTTOM)))


## 지금 보이는 전장 안쪽. 카메라가 없으면 캔버스 변환으로.
static func rect() -> Rect2:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return Rect2()
	var vp := tree.root.get_viewport()  # 캔버스 변환으로 (카메라를 Feedback이 못 쥔 판에서도, 12-18 와키 안내와 같은 탈)
	var r := CameraView.rect(vp)  # 흔들림 뺀 화면 (연출이 판정에 새지 않게, 12-21)
	if r.size == Vector2.ZERO:
		r = vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()
	return inset(r)


## 순수: 보이지만 단추에 걸리는 아래 띠 (화면 안에 놓을 데가 없을 때 여기만은 피한다 — 옆이나 화면 밖이 낫다, 걸어가면 가운데로 온다).
static func strip_of(screen: Rect2) -> Rect2:
	var from := 1.0 - BOTTOM - 0.06  # 영웅이 대장 쪽으로 몇 걸음 가면 화면이 따라 올라간다
	return Rect2(screen.position + Vector2(0, screen.size.y * from), Vector2(screen.size.x, screen.size.y * (1.06 - from)))


static func strip() -> Rect2:
	var r := rect()
	if not r.has_area():
		return Rect2()
	var tall := r.size.y / (1.0 - TOP - BOTTOM)
	return strip_of(Rect2(r.position - Vector2(SIDE, tall * TOP), Vector2(r.size.x + SIDE * 2.0, tall)))


## 화면 밖에 놓을 때의 자리 한계 (카메라가 없거나 한계가 없으면 빈 사각).
static func reach() -> Rect2:
	var tree := Engine.get_main_loop() as SceneTree
	var vp := tree.root.get_viewport() if tree and tree.root else null
	var cam := vp.get_camera_2d() if vp else null
	if cam == null:
		return Rect2()
	return reach_in(Rect2(cam.limit_left, cam.limit_top, float(cam.limit_right) - cam.limit_left, float(cam.limit_bottom) - cam.limit_top), CameraView.half(vp, cam))
