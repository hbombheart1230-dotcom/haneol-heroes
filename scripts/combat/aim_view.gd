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


## 화면 밖에서도 평타로 쳐도 되는 적 (세종 33): 지금 싸우러 다가오는 적만. 솟는 중·숨은 매복·무적 틈·휩쓸기 중(OffscreenCatchup.eligible)과
## 제자리에 박힌 대장(move_speed 0)·필살을 모으느라 선 대장·이미 자리를 잡은 제자리 대형(HOLD)은 뺀다
## — 못 다가오는 것을 멀리서 공짜로 깎지 않게. 광폭 대장은 다가오니 넣고, 무력화로 쓰러뜨린 대장은 영웅이 번 틈이라 넣는다.
static func fights(e: Enemy) -> bool:
	if e == null or e.data == null or not e.can_process() or BossBreakCheck.checking(e):
		return false
	if e.formation and e.formation.data and e.formation.data.move == FormationData.Move.HOLD and e.formation._held:
		return false
	return OffscreenCatchup.eligible(e) or (BossFrenzy.on(e) and e.data.move_speed > 0.0 and e.phase_invuln <= 0.0 \
		and not EnemyLeap.is_hidden(e))


## view가 비었으면 늘 참.
static func allows(view: Rect2, p: Vector2) -> bool:
	return not view.has_area() or view.has_point(p)
