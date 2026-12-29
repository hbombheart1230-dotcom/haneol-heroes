class_name StageSelectSide
extends RefCounted
## 전장 고르기의 무한 갈래 (StageSelectTabs가 고름, 사용자 12-25 "끝없는전장 적장사냥 잘 안보여 공간 넓자나 … 그림도 넣고"):
## 준비된 곁 모드마다 큰 그림 패 하나씩, 전장 패 셋이 있던 자리를 채운다. 그림이 먼저, 글은 이름 · 짧은 설명 · 으뜸 기록 한 줄.
## 패를 누르면 그 모드가 지금 영웅으로 바로 시작한다 (사용자 12-24 "굳이 선택을 두 번 하게 만들 필요는 없을 듯").
## 세로 화면은 위아래로, 넓은 화면 (폴드 안쪽)은 나란히. 원정 보기에서는 안 보인다. sel = StageSelect (고리 없게 형 없이 받는다).

const PX := 62
const BLURB_PX := UiStyle.BODY_PX
const SUB_PX := UiStyle.NOTE_PX
const SUB_MIN := UiStyle.NOTE_PX
const PAD := 28.0
const BTN := Vector2(156.0, 78.0)
## 화면 너비가 높이의 이만큼을 넘으면 패를 나란히.
const WIDE := 0.8
## 그림 밝기: 열림 · 잠김.
const LIT := 1.0
const SHUT := 0.4
## StageSelect.press 번호: i째 패 = WHAT - i (패마다 달라야 한 패에서 짚고 다른 패에서 떼면 아무 일 없다).
const WHAT := -60

## 읽어 둔 그림 (경로 → 그림). 무한 갈래를 볼 때만 들고 있는다 (판 안 메모리에 남지 않게).
static var _art := {}


static func shown(sel: Control) -> bool:
	return StageSelectTabs.side_on(sel)


## 패들이 채우는 자리 전체 (전장 패 셋이 있던 자리).
static func rect(vp: Vector2) -> Rect2:
	return StageSelectTabs.field(vp)


## i째 모드의 패 (n = 준비된 모드 수).
static func rect_of(vp: Vector2, i: int, n: int = -1) -> Rect2:
	var f := rect(vp)
	n = maxi(SideMode.shown().size() if n < 0 else n, 1)
	if vp.x > vp.y * WIDE:
		var w := (f.size.x - StageSelect.GAP * (n - 1)) / n
		return Rect2(f.position.x + i * (w + StageSelect.GAP), f.position.y, w, f.size.y)
	var h := (f.size.y - StageSelect.GAP * (n - 1)) / n
	return Rect2(f.position.x, f.position.y + i * (h + StageSelect.GAP), f.size.x, h)


## 이 자리의 패 번호 (패 사이 틈·밖이면 -1).
static func at(vp: Vector2, pos: Vector2) -> int:
	for i in SideMode.shown().size():
		if rect_of(vp, i).has_point(pos):
			return i
	return -1


## 선 패 (높이가 더 김, 나란히 놓일 때)인가: 글을 가운데로 모으고 출전 단추를 맨 아래에.
static func tall(r: Rect2) -> bool:
	return r.size.y > r.size.x


## 패 r의 출전 단추 (보이는 단추 — 누르는 자리는 패 전체).
static func button_rect(r: Rect2) -> Rect2:
	var x := r.get_center().x - BTN.x * 0.5 if tall(r) else r.end.x - PAD - BTN.x
	return Rect2(Vector2(x, r.end.y - PAD - BTN.y), BTN)


## 패 r의 글 자리: [왼쪽 x, 너비, 이름 y, 설명 y, 기록 y] (y = 글 밑줄).
static func text_at(r: Rect2) -> Array[float]:
	var up := BTN.y + 26.0 if tall(r) else 0.0
	var w := r.size.x - PAD * 2.0 - (0.0 if tall(r) else BTN.x + 16.0)
	var y := r.end.y - PAD - up
	return [r.position.x + PAD, w, y - 78.0, y - 38.0, y - 2.0]


static func draw(sel: Control, vp: Vector2) -> void:
	if not shown(sel):
		return
	var list := SideMode.shown()
	for i in list.size():
		_card(sel, list[i], rect_of(vp, i, list.size()), sel.press_what() == WHAT - i)


static func _card(sel: Control, d: SideModeData, r: Rect2, down: bool) -> void:
	var shut := SideMode.locked(d.id)
	var gold := UiStyle.GOLD_DIM if shut else UiStyle.GOLD
	UiStyle.press_panel(sel, r, down, gold)
	var inner := r.grow(-9.0)
	var tex := art_of(d)
	if tex:
		var k := (SHUT if shut else LIT) * (0.8 if down else 1.0)
		sel.draw_texture_rect_region(tex, inner, StageCardDrawer.cover(tex.get_size(), inner.size, d.art_focus), Color(k, k, k))
	var at := text_at(r)
	var y0 := at[2] - 120.0  # 글 밑으로 갈수록 옻칠이 짙어진다 (그림 위쪽은 그대로 밝게)
	var y1 := at[2] + 10.0
	var clear := Color(UiStyle.LACQUER, 0.0)
	var dark := Color(UiStyle.LACQUER, 0.9)
	sel.draw_polygon(PackedVector2Array([Vector2(inner.position.x, y0), Vector2(inner.end.x, y0), Vector2(inner.end.x, y1), Vector2(inner.position.x, y1)]),
		PackedColorArray([clear, clear, dark, dark]))
	sel.draw_rect(Rect2(inner.position.x, y1, inner.size.x, inner.end.y - y1), dark)
	var mid := tall(r)
	var blurb := Loc.t(d.blurb)
	var sub := sub_line(d, sel.hero, sel.progress)
	_line(sel, UiStyle.TITLE_FONT, Vector2(at[0], at[2]), Loc.t(d.title), _fit(Loc.t(d.title), PX, at[1], 30), gold, at[1], mid)
	_line(sel, UiStyle.BODY_FONT, Vector2(at[0], at[3]), blurb, _fit(blurb, BLURB_PX, at[1], SUB_MIN), Color(UiStyle.PAPER, 0.55 if shut else 0.95), at[1], mid)
	_line(sel, UiStyle.BODY_FONT, Vector2(at[0], at[4]), sub, sub_px(sub, at[1]), Color(UiStyle.GOLD, 0.85), at[1], mid)
	var b := button_rect(r)
	if shut:  # 잠긴 원정·전장 패와 같은 흐린 금빛 + 자물쇠
		StageCardTier.draw_lock(sel, b.get_center() + Vector2(0.0, 18.0))
	else:
		UiStyle.button(sel, b, "출전 〉", 38, down)


static func _line(sel: Control, font: Font, pos: Vector2, s: String, px: int, col: Color, w: float, mid: bool) -> void:
	UiStyle.text(sel, font, pos, s, px, col, w if mid else -1.0, Color(0, 0, 0, 0.8), 5)


## 패 그림. 뒤에서 읽고 (갈래를 바꿀 때 멈칫하지 않게) 다 읽히기 전에는 null.
static func art_of(d: SideModeData) -> Texture2D:
	if d.art_path == "" or _art.has(d.art_path):
		return _art.get(d.art_path)
	match ResourceLoader.load_threaded_get_status(d.art_path):
		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			if ResourceLoader.load_threaded_request(d.art_path) != OK:
				_art[d.art_path] = null
		ResourceLoader.THREAD_LOAD_LOADED:
			_art[d.art_path] = ResourceLoader.load_threaded_get(d.art_path) as Texture2D
		ResourceLoader.THREAD_LOAD_FAILED:
			_art[d.art_path] = null
	return _art.get(d.art_path)


## 전장 고르기가 숨으면 (판이 열림·영웅 고르기) 그림을 놓는다. 다음 틈에 부른다: 전장을 기다리며 바로 다시 보이는 때엔 그대로.
static func on_visibility(sel: Variant) -> void:
	if not is_instance_valid(sel) or not sel.visible:
		drop_art()


static func drop_art() -> void:
	_art.clear()


## 설명 아래 한 줄: 잠겼으면 왜, 아니면 으뜸 기록 (난이도마다 따로인 모드는 난이도 단추에 보이는 난이도 것), 맛보기만 열렸으면 몇 칸까지.
static func sub_line(d: SideModeData, hero: HeroData, progress: CampaignProgress = null) -> String:
	if SideMode.locked(d.id):
		return Loc.t(FullUnlock.LOCK_LABEL)
	var list := DifficultyList.get_default()
	var id := DifficultyUnlock.effective_id(GameSettings.difficulty_id, hero, hero, progress, list) if progress else GameSettings.difficulty_id
	var rec := SideRecords.best(d.id, hero.id, list.level_of(id)) if hero else {}
	if not rec.is_empty() and d.best != "":
		return d.line_for(rec, d.best)
	if SideMode.step_locked(d.id, d.free_steps):
		return Loc.t("앞 %d칸까지 열림") % d.free_steps
	return Loc.t("아직 기록 없음")


## 순수: 기록 한 줄이 칸 안에 들어가는 글씨 크기.
static func sub_px(s: String, w: float) -> int:
	return _fit(s, SUB_PX, w, SUB_MIN)


## 한글도 줄인다 (UiStyle.fit_px는 영어에서만 줄인다).
static func _fit(s: String, px: int, w: float, least: int) -> int:
	var got := UiStyle.BODY_FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return px if got <= w else maxi(int(px * w / got), least)


## 패를 누름: 그 모드가 지금 영웅으로 바로 시작한다. 전체판에서 열리는 모드면 구매 창 (전장 고르기 위에 뜨니 닫으면 같은 영웅 자리).
static func press(sel: Control, i: int) -> void:
	var list := SideMode.shown()
	if i < 0 or i >= list.size():
		return
	var d := list[i]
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


## 이 모드의 패를 누른 것처럼 (촬영·시험). 그 모드가 안 보이면 false.
static func pick(sel: Control, mode: StringName) -> bool:
	var list := SideMode.shown()
	for i in list.size():
		if list[i].id == mode:
			press(sel, i)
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
