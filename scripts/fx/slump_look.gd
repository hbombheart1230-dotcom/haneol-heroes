class_name SlumpLook
extends RefCounted
## 기꺾인 대장이 무너져 온 자리가 화면 끝에 걸리면 카메라가 잠깐 둘 사이로 (메인 12-23): IN초에 옮기고 HOLD초 뒤 OUT초에 돌아온다.
## 그림만 (시뮬·카메라 없는 판에서는 안 함). 거인은 GiantFrame이 이미 화면을 맞추므로 건드리지 않는다.

const MAX := 130.0
const IN := 0.3
const HOLD := 1.2
const OUT := 0.5
const TWEEN := &"slump_look_tween"
const BASE := &"slump_look_base"


## 순수: 몸(body)이 화면(view) 안에 다 들게 카메라를 옮길 양 (limit까지).
static func shift(view: Rect2, body: Rect2, limit: float) -> Vector2:
	var d := Vector2.ZERO
	d.x = minf(body.position.x - view.position.x, 0.0) + maxf(body.end.x - view.end.x, 0.0)
	d.y = minf(body.position.y - view.position.y, 0.0) + maxf(body.end.y - view.end.y, 0.0)
	return d.limit_length(limit)


## 돌던 카메라를 멈추고 쉬는 자리로.
static func drop(cam: Camera2D) -> void:
	var old: Variant = cam.get_meta(TWEEN) if cam.has_meta(TWEEN) else null  # 기본값 null이면 없을 때 오류를 찍는다
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).kill()
		cam.position = cam.get_meta(BASE, cam.position)


static func frame(e: Enemy, to: Vector2) -> void:
	var fb := Feedback.instance
	if GameTime.clock.is_valid() or fb == null or fb.camera == null or fb.camera.get_node_or_null(GiantFrame.NODE):
		return
	var cam := fb.camera
	var view := CameraView.shown_rect(cam.get_viewport())
	if not view.has_area():
		return
	var r := e.body_radius * e.size_mult
	var need := shift(view.grow_individual(-30.0, -view.size.y * 0.16, -30.0, -view.size.y * 0.1), Rect2(to - Vector2(r, r * 2.0), Vector2(r * 2.0, r * 2.3)), MAX)
	var lagged := StormLagCam.hand_over(cam)  # 칼바람으로 덜 따라가던 카메라 (37): 끝나면 영웅에게
	var took := PilsalMidCam.hand_over(cam) or lagged  # 답 창 동안 가운데로 가 있던 카메라 (12-24): 거기서 이어받아 끝나면 영웅에게
	if need.length() < 4.0 and not took:
		return
	drop(cam)
	var from := cam.position
	var base := Vector2.ZERO if took else from
	cam.set_meta(BASE, base)
	var tw := cam.create_tween()
	tw.tween_property(cam, "position", from + need, IN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(HOLD)
	tw.tween_property(cam, "position", base, OUT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	cam.set_meta(TWEEN, tw)
