class_name StageSelectRush
extends RefCounted
## 전장 고르기의 "대장 바로" 단추 (시험판 전용, BossRush): 누르면 켬·끔, 켠 채 전장을 고르면 우두머리 싸움부터.
## 오른쪽 위 톱니 아래, 초상·제목과 겹치지 않는 자리. 릴리스에서는 안 보이고 눌리지 않는다.


static func shown() -> bool:
	return TestToggles.enabled()


static func rect(vp: Vector2) -> Rect2:
	return Rect2(vp.x - 260.0, 220.0, 236.0, 72.0)


static func label() -> String:
	return "대장 바로: 켬" if BossRush.armed else "대장 바로: 끔"


static func press() -> void:
	BossRush.armed = not BossRush.armed
	Feedback.ui()


static func draw(c: CanvasItem, vp: Vector2, pressed: bool) -> void:
	if shown():
		UiStyle.button(c, rect(vp), label(), 30, pressed or BossRush.armed)
