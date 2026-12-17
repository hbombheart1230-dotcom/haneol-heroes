class_name AimView
extends RefCounted
## 화면 안 적만 겨누기 (세종 가안, 메인 12-16 "화면 밖 적을 먼 데서 안전하게 깎음"): 자동 겨눔·기술 겨눔이 보이는 화면(+여백) 안의 적만 고른다.
## 화면 = CameraView.settled_rect (따라가기 다 된 화면 — 폰과 같고, 빠른 시뮬에서도 출렁이지 않음). 피해·사거리 수치는 그대로.
## margin < 0 이면 끔(빈 Rect2 = 모두 허용, 예전 그대로). 카메라가 없으면(시험) 끔.


static func rect(node: Node, margin: float) -> Rect2:
	if margin < 0.0 or node == null or not node.is_inside_tree():
		return Rect2()
	var v := CameraView.settled_rect(node.get_viewport())
	return v.grow(margin) if v.has_area() else Rect2()


## view가 비었으면 늘 참.
static func allows(view: Rect2, p: Vector2) -> bool:
	return not view.has_area() or view.has_point(p)
