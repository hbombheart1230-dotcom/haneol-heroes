class_name CameraView
extends RefCounted
## 판정용 화면 (메인 12-08 "연출이 판정에 새면 안 됨"): 카메라 연출(화면 흔들림·튕김 = Camera2D.offset, Feedback이 매 프레임 씀)을 뺀
## 카메라 중심과 보이는 영역. 적 등장 자리·주머니·쏘기 화면 판정·별 겨눔·전장 사건 자리·탄 지우기가 이것을 쓴다.
## 예전엔 흔들린 화면 중심(get_screen_center_position·canvas transform)을 써서 흔들림 난수가 판정에 새, 같은 씨앗 판이 첫 타격부터
## 갈렸다 (자동 조작 [vs-trace] f80, 난이도 세션 12-08). 그림(가장자리 표시·끝 연출 등)은 흔들린 화면 그대로 쓴다.


const LAG := &"storm_lag"  ## 칼바람으로 덜 따라간 몫 [지금 화면이 밀린 px, 목표 자리가 밀린 px] (StormLagCam이 쓴다)


## 흔들림과 칼바람의 덜 따라가기를 뺀 카메라 중심 (따라가기·전장 끝 막힘은 그대로).
static func center(cam: Camera2D) -> Vector2:
	return cam.get_screen_center_position() - cam.offset - lag(cam)[0]


static func lag(cam: Camera2D) -> PackedVector2Array:
	return cam.get_meta(LAG) if cam.has_meta(LAG) else PackedVector2Array([Vector2.ZERO, Vector2.ZERO])


## 눈에 보이는 그대로의 영역 (흔들림만 뺌): 손가락으로 찍은 자리·카메라 틀 잡기.
static func shown_rect(vp: Viewport) -> Rect2:
	var r := rect(vp)
	return Rect2(r.position + lag(vp.get_camera_2d())[0], r.size) if r.has_area() else r


## 보이는 화면 반폭·반높이 (월드 px, 줌 반영).
static func half(vp: Viewport, cam: Camera2D) -> Vector2:
	return vp.get_visible_rect().size / cam.zoom * 0.5


## 흔들림을 뺀 보이는 월드 영역. 카메라가 없으면 빈 Rect2 (부르는 쪽이 먼저 본다).
static func rect(vp: Viewport) -> Rect2:
	var cam := vp.get_camera_2d() if vp else null
	if cam == null:
		return Rect2()
	var h := half(vp, cam)
	return Rect2(center(cam) - h, h * 2.0)


## 따라가기가 다 따라왔을 때의 보이는 월드 영역: 카메라 목표 자리(부드럽게 따라가기·흔들림 전)를 끝 막힘 안으로.
## 폰에서는 rect와 거의 같고, 빨리 돌리는 시뮬(시간 배율·고정 틱)에서 부드럽게 따라가기가 출렁여도 흔들리지 않는다 (세종 겨누기 12-16).
static func settled_rect(vp: Viewport) -> Rect2:
	var cam := vp.get_camera_2d() if vp else null
	if cam == null:
		return Rect2()
	var h := half(vp, cam)
	return Rect2(held(cam, h, cam.get_target_position() - lag(cam)[1]) - h, h * 2.0)


## 화면 중심 c를 전장 끝 막힘 안으로 (h = 반폭·반높이).
static func held(cam: Camera2D, h: Vector2, c: Vector2) -> Vector2:
	c.x = clampf(c.x, cam.limit_left + h.x, cam.limit_right - h.x) if cam.limit_right - cam.limit_left > h.x * 2.0 else (cam.limit_left + cam.limit_right) * 0.5
	c.y = clampf(c.y, cam.limit_top + h.y, cam.limit_bottom - h.y) if cam.limit_bottom - cam.limit_top > h.y * 2.0 else (cam.limit_top + cam.limit_bottom) * 0.5
	return c
