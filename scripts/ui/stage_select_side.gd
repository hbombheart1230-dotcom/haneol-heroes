class_name StageSelectSide
extends RefCounted
## 전장 고르기의 곁 모드 단추 (StageSelect에서 나눔, 400줄 규칙): 아래 줄 바로 위 한 줄. 준비된 모드마다 큰 단추 하나씩
## 나란히 (사용자 12-24 "끝없는 싸움 적장 사냥은 너무 칸이 작다": 얇은 한 줄 → 둘로 나눠 크게). 누르면 ModePanel이 그 모드에 빛을 두고 펼쳐진다.
## 원정 보기에서는 안 보인다 (다른 영웅의 전장 목록). sel = StageSelect (고리 없게 형 없이 받는다).

const H := 96.0
const GAP := 12.0
## 단추 줄과 아래 줄 사이: 난이도 잠김 안내 한 줄(DifficultyPick)이 거기 뜬다 — 겹치지 않게 그만큼 띄운다.
const BELOW := 26.0
const PX := 48
## StageSelect.press 번호.
const WHAT := -6
const PANEL := &"ModePanel"

## 마지막에 짚은 단추 (몇째 모드): 눌린 빛·펼칠 때 빛 둘 패.
static var last := 0


static func shown(sel: Control) -> bool:
	return not sel.expedition and not SideMode.shown().is_empty()


## 전장 패를 위로 미는 높이 (단추 줄이 들어갈 자리). 준비된 모드가 없으면 0 = 지금 그대로.
static func lift() -> float:
	return H + BELOW if not SideMode.shown().is_empty() else 0.0


## 단추 줄 전체.
static func rect(vp: Vector2) -> Rect2:
	return Rect2(24.0, vp.y - 150.0 - BELOW - H, vp.x - 48.0, H)


## i째 모드의 단추 (n = 준비된 모드 수).
static func rect_of(vp: Vector2, i: int, n: int = -1) -> Rect2:
	var row := rect(vp)
	n = maxi(SideMode.shown().size() if n < 0 else n, 1)
	var w := (row.size.x - GAP * (n - 1)) / n
	return Rect2(row.position.x + i * (w + GAP), row.position.y, w, H)


## 이 자리가 단추인가 (단추 사이 틈은 아님). 짚은 단추를 last에 적는다.
static func hit(vp: Vector2, pos: Vector2) -> bool:
	for i in SideMode.shown().size():
		if rect_of(vp, i).has_point(pos):
			last = i
			return true
	return false


static func draw(sel: Control, vp: Vector2) -> void:
	if not shown(sel):
		return
	var list := SideMode.shown()
	for i in list.size():
		var r := rect_of(vp, i, list.size())
		var s := Loc.t(list[i].title)
		UiStyle.button(sel, r, s, UiStyle.fit_px(UiStyle.TITLE_FONT, s, PX, r.size.x - 28.0, 20), sel.press_what() == WHAT and last == i)


static func panel(sel: Control) -> ModePanel:
	return sel.get_node_or_null(NodePath(PANEL)) as ModePanel


## 펼친 칸이 터치를 받는 중인가.
static func busy(sel: Control) -> bool:
	var p := panel(sel)
	return p != null and p.visible


## 단추를 누름: 칸을 펼친다 (처음이면 만든다).
static func press(sel: Control) -> void:
	var p := panel(sel)
	if p == null:
		p = ModePanel.new()
		p.name = PANEL
		sel.add_child(p)
		sel.move_child(p, 0)  # 구매 창·두루마리보다 아래 (그 창들이 위에 뜬다)
		p.stage_picked.connect(func(id: StringName) -> void:
			sel.hide()
			sel.stage_picked.emit(id))
		p.flow_picked.connect(func(mode: StringName) -> void: begin_flow(sel, mode))
		p.buy_asked.connect(func(why: String) -> void: sel._ask_to_buy(why))
	Feedback.ui()
	p.open(sel.hero, last)


## 제 흐름이 있는 모드 (적장 사냥): 흐름이 전장·난이도를 정하고 판 전 화면 순서로 넘긴다.
static func begin_flow(sel: Control, mode: StringName) -> void:
	var main := sel.get_tree().current_scene
	var f := SideMode.flow(mode)
	if f == null or main == null or not ("flow" in main):
		SideMode.stop()
		return
	sel.hide()
	f.start(main, sel.hero)
	main.flow.next()


## 전장 고르기가 열릴 때: 결과 화면 "전체판 열기"로 왔으면 구매 창을 한 번 띄운다.
static func on_open(sel: Control) -> void:
	var d := SideMode.data(SideMode.ask_buy)
	SideMode.ask_buy = &""
	if d:
		sel._ask_to_buy(Loc.t("%s의 나머지는 전체판에서 열립니다") % Loc.t(d.title))
