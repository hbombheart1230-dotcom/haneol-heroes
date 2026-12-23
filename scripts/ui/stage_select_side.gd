class_name StageSelectSide
extends RefCounted
## 전장 고르기의 곁 모드 단추 (StageSelect에서 나눔, 400줄 규칙): 아래 줄 바로 위 한 줄. 준비된 모드가 하나면 그 이름,
## 둘이면 둘 다 읽히게 ("끝없는 싸움 · 적장 사냥", 메인 12-23). 누르면 ModePanel이 전장 고르기 위에 펼쳐진다.
## 원정 보기에서는 안 보인다 (다른 영웅의 전장 목록). sel = StageSelect (고리 없게 형 없이 받는다).

const H := 64.0
const GAP := 12.0
## 단추 줄과 아래 줄 사이: 난이도 잠김 안내 한 줄(DifficultyPick)이 거기 뜬다 — 겹치지 않게 그만큼 띄운다.
const BELOW := 26.0
const PX := 30
## StageSelect.press 번호.
const WHAT := -6
const PANEL := &"ModePanel"


static func shown(sel: Control) -> bool:
	return not sel.expedition and not SideMode.shown().is_empty()


## 전장 패를 위로 미는 높이 (단추 줄이 들어갈 자리). 준비된 모드가 없으면 0 = 지금 그대로.
static func lift() -> float:
	return H + BELOW if not SideMode.shown().is_empty() else 0.0


static func rect(vp: Vector2) -> Rect2:
	return Rect2(24.0, vp.y - 150.0 - BELOW - H, vp.x - 48.0, H)


static func label() -> String:
	var names := PackedStringArray()
	for d in SideMode.shown():
		names.append(Loc.t(d.title))
	return " · ".join(names)


static func draw(sel: Control, vp: Vector2) -> void:
	if not shown(sel):
		return
	var r := rect(vp)
	var s := label()
	UiStyle.button(sel, r, s, UiStyle.fit_px(UiStyle.TITLE_FONT, s, PX, r.size.x - 32.0, 18), sel.press_what() == WHAT)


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
	p.open(sel.hero)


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
