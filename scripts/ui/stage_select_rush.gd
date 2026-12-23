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
	RushPath.ask = BossRush.armed  # 손으로 켠 판만 싸움 전에 묻는다
	Feedback.ui()


## 바로 위 단추 (켰을 때만, 톱니와 "대장 바로" 사이 — 아래는 첫 전장 패를 가린다): 기억한 패의 길. 누르면 잊는다 = 다음 싸움 전에 다시 고름.
static func path_rect(vp: Vector2) -> Rect2:
	var r := rect(vp)
	return Rect2(r.position.x, r.position.y - 62.0, r.size.x, 54.0)


static func path_label(h: HeroData) -> String:
	var way := RushPath.way_for(h)
	return Loc.t("패: %s") % (Loc.t(RushPath.title(h, way)) if way != &"" else Loc.t("싸움 전에"))


## 누른 곳의 StageSelect.press 번호 (-5 켬·끔, -7 패의 길, 아니면 -99). own = 내 전장 보기 (원정은 표에 패가 없어 길도 없다).
static func what_at(pos: Vector2, vp: Vector2, own: bool = true) -> int:
	if not shown():
		return -99
	if rect(vp).has_point(pos):
		return -5
	return -7 if own and BossRush.armed and path_rect(vp).has_point(pos) else -99


static func press_path() -> void:
	RushPath.picked = &""
	Feedback.ui()


static func draw(c: CanvasItem, vp: Vector2, what: int, h: HeroData, own: bool = true) -> void:
	if not shown():
		return
	UiStyle.button(c, rect(vp), label(), 30, what == -5 or BossRush.armed)
	if own and BossRush.armed:
		var s := path_label(h)
		UiStyle.button(c, path_rect(vp), s, UiStyle.fit_px(UiStyle.TITLE_FONT, s, 26, path_rect(vp).size.x - 24.0, 18), what == -7)
