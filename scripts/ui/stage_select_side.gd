class_name StageSelectSide
extends RefCounted
## 전장 고르기의 곁 모드 단추 (StageSelect에서 나눔, 400줄 규칙): 아래 줄 바로 위 한 줄. 준비된 모드마다 큰 단추 하나씩
## 나란히 (사용자 12-24 "끝없는 싸움 적장 사냥은 너무 칸이 작다": 얇은 한 줄 → 둘로 나눠 크게). 누르면 그 모드가 지금 영웅으로 바로 시작한다
## (사용자 12-24 "굳이 선택을 두 번 하게 만들 필요는 없을 듯": 고르는 창을 뺐다). 창에 있던 기록·설명은 이름 아래 작은 한 줄로.
## 원정 보기에서는 안 보인다 (다른 영웅의 전장 목록). sel = StageSelect (고리 없게 형 없이 받는다).

const H := 96.0
const GAP := 12.0
## 단추 줄과 아래 줄 사이: 난이도 잠김 안내 한 줄(DifficultyPick)이 거기 뜬다 — 겹치지 않게 그만큼 띄운다.
const BELOW := 26.0
const PX := 48
## 이름 아래 작은 한 줄.
const SUB_PX := 21
const SUB_MIN := 14
## StageSelect.press 번호.
const WHAT := -6

## 마지막에 짚은 단추 (몇째 모드): 눌린 빛·시작할 모드.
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
		var on: bool = sel.press_what() == WHAT and last == i
		var w := r.size.x - 28.0
		var shut := SideMode.locked(list[i].id)
		UiStyle.state_panel(sel, r, on, UiStyle.GOLD_DIM if shut else UiStyle.GOLD)
		var s := Loc.t(list[i].title)
		var px := int(UiStyle.fit_px(UiStyle.TITLE_FONT, s, PX, w, 20) * 0.78)
		UiStyle.state_text(sel, r.position + Vector2(0, 46.0), s, px, on, UiStyle.GOLD_DIM if shut else UiStyle.GOLD, r.size.x)
		var sub := sub_line(list[i], sel.hero)
		UiStyle.state_text(sel, r.position + Vector2(0, 78.0), sub, sub_px(sub, w), on, Color(UiStyle.PAPER, 0.55 if shut else 0.85), r.size.x)  # 잠김은 원정 단추와 같은 흐린 글


## 이름 아래 작은 한 줄: 잠겼으면 왜, 기록이 있으면 으뜸 기록 (난이도마다 따로인 모드는 지금 고른 난이도 것),
## 맛보기만 열렸으면 몇 칸까지, 아니면 짧은 설명.
static func sub_line(d: SideModeData, hero: HeroData) -> String:
	if SideMode.locked(d.id):
		return Loc.t(FullUnlock.LOCK_LABEL)
	var level := DifficultyList.get_default().level_of(GameSettings.difficulty_id)
	var rec := SideRecords.best(d.id, hero.id, level) if hero else {}
	if not rec.is_empty() and d.best != "":
		return d.line_for(rec, d.best)
	if SideMode.step_locked(d.id, d.free_steps):
		return Loc.t("앞 %d칸까지 열림") % d.free_steps
	return Loc.t(d.blurb)


## 순수: 작은 한 줄이 단추 안에 들어가는 글씨 크기 (한글도 줄인다: fit_px는 영어에서만 줄인다).
static func sub_px(s: String, w: float) -> int:
	var got := UiStyle.BODY_FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, SUB_PX).x
	return SUB_PX if got <= w else maxi(int(SUB_PX * w / got), SUB_MIN)


## 단추를 누름: 그 모드가 지금 영웅으로 바로 시작한다. 전체판에서 열리는 모드면 구매 창 (전장 고르기 위에 뜨니 닫으면 같은 영웅 자리).
static func press(sel: Control) -> void:
	var list := SideMode.shown()
	if last < 0 or last >= list.size():
		return
	var d := list[last]
	Feedback.ui()
	if SideMode.locked(d.id):
		sel._ask_to_buy(Loc.t("%s은 전체판에서 열립니다") % Loc.t(d.title))
		return
	if not SideMode.start(d.id, sel.hero):
		return
	var st := d.stage_for(sel.hero.id)
	if st == &"":
		begin_flow(sel, d.id)
		return
	sel.hide()
	sel.stage_picked.emit(st)


## 이 모드의 단추를 누른 것처럼 (촬영·시험). 그 모드가 안 보이면 false.
static func pick(sel: Control, mode: StringName) -> bool:
	var list := SideMode.shown()
	for i in list.size():
		if list[i].id == mode:
			last = i
			press(sel)
			return true
	return false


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
		sel._ask_to_buy(Loc.t("%s은 전체판에서 열립니다" if SideMode.locked(d.id) else "%s의 나머지는 전체판에서 열립니다") % Loc.t(d.title))
