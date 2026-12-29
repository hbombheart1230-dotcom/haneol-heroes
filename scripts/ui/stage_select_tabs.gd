class_name StageSelectTabs
extends RefCounted
## 전장 고르기의 두 갈래 (사용자 12-25 "카테고리를 전장하고 무한으로 나눠서 그림도 넣고"): 위 제목 자리의 나란한 단추 전장 | 무한.
## 전장 = 전장 패 셋, 무한 = 곁 모드 큰 그림 패 둘 (StageSelectSide). 아래 줄 (영웅 고르기·원정·난이도)은 두 갈래 모두 그대로.
## 고른 갈래는 앱이 켜져 있는 동안만 기억한다 (저장 안 함: 껐다 켜면 전장). 원정 보기는 전장 갈래의 일 — 갈래 단추 대신 예전 제목.
## 패가 놓이는 자리(field)도 여기서: 두 갈래가 같은 자리를 채워 바뀔 때 화면이 들썩이지 않는다.

## StageSelect.press 번호: 전장 -8, 무한 -9.
const WHAT_STAGES := -8
const WHAT_SIDE := -9
const NAMES: Array[String] = ["전장", "무한"]
## 손가락 크기 (menu_check TAP_MIN 84).
const H := 84.0
const GAP := 12.0
const PX := 44
## 갈래 단추 아래 끝과 첫 패 사이 (안내 한 줄이 들어간다).
const OVER := 46.0
## 가장 낮은 화면(1280)에서 첫 패가 올라갈 수 있는 높이 (초상 아래 끝 212 + 갈래 단추 + 안내 줄 밑).
const FIELD_TOP := 344.0
## 패 자리 아래 끝 = 화면 아래에서 이만큼 위 (난이도 잠김 안내 한 줄이 그 사이에 뜬다).
const FIELD_BOTTOM := 200.0
## 전장 패가 커질 수 있는 높이.
const CARD_MAX := 290.0
## 켜진 갈래의 바탕 (옻칠에 금빛이 밴다).
const ON_FILL := Color(0.25, 0.185, 0.08, 0.96)
const ON_INK := Color(1.0, 0.86, 0.5)
## 무한 갈래를 아직 안 눌러 봤으면 붓 점 하나 (GameSettings.hints_seen에 남긴다).
const SEEN := "side_tab"

## 무한 갈래를 골랐나.
static var side := false


## 갈래 단추가 보이나 (원정 보기가 아니고, 준비된 곁 모드가 있을 때).
static func shown(sel: Control) -> bool:
	return not sel.expedition and not SideMode.shown().is_empty()


## 지금 무한 갈래를 보고 있나.
static func side_on(sel: Control) -> bool:
	return side and shown(sel)


## 전장 패 높이: 자리가 넉넉하면 커진다 (원정 보기는 이름 아래 단추가 있어 CARD_H 그대로).
static func card_h(vp: Vector2, n: int, expedition: bool) -> float:
	if expedition:
		return StageSelect.CARD_H
	var room := vp.y - FIELD_BOTTOM - FIELD_TOP - (n - 1) * StageSelect.GAP
	return clampf(floorf(room / n), StageSelect.CARD_H, CARD_MAX)


static func card_rect(vp: Vector2, i: int, n: int, expedition: bool) -> Rect2:
	var h := card_h(vp, n, expedition)
	var top := vp.y - FIELD_BOTTOM - n * h - (n - 1) * StageSelect.GAP
	return Rect2(24, top + i * (h + StageSelect.GAP), vp.x - 48, h)


## 전장 패 셋이 놓이는 자리 전체 = 무한 갈래의 그림 패 둘이 채우는 자리.
static func field(vp: Vector2, n: int = 3) -> Rect2:
	return card_rect(vp, 0, n, false).merge(card_rect(vp, n - 1, n, false))


## i째 갈래 단추 (0 전장, 1 무한). 시험판 "대장 바로" 단추와 같은 높이면 그 왼쪽까지만.
static func rect(vp: Vector2, i: int, top: float = -1.0) -> Rect2:
	var y := (field(vp).position.y if top < 0.0 else top) - OVER - H
	var right := vp.x - 24.0
	var rush := StageSelectRush.rect(vp).merge(StageSelectRush.path_rect(vp))
	if StageSelectRush.shown() and rush.end.y > y - 8.0 and rush.position.y < y + H + 8.0:
		right = rush.position.x - 12.0
	var w := (right - 24.0 - GAP) * 0.5
	return Rect2(24.0 + i * (w + GAP), y, w, H)


## 누른 곳의 press 번호 (아니면 -99).
static func what_at(sel: StageSelect, pos: Vector2) -> int:
	if shown(sel):
		for i in 2:
			if rect(sel._vp(), i, sel.card_rect(0).position.y).has_point(pos):
				return WHAT_STAGES - i
	return -99


static func press(sel: StageSelect, w: int) -> void:
	choose(w == WHAT_SIDE)
	if side and fresh():
		GameSettings.mark_hint_seen(SEEN)
		GameSettings.save_settings()
	Feedback.ui()
	sel.queue_redraw()


static func choose(to_side: bool) -> void:
	side = to_side
	if not side:
		StageSelectSide.drop_art()  # 그림은 볼 때만 들고 있는다


## 뒤로 단추: 무한 갈래면 전장 갈래로 돌아간다 → true.
static func back(sel: StageSelect) -> bool:
	if not side_on(sel):
		return false
	choose(false)
	sel.queue_redraw()
	return true


## 무한 갈래를 아직 한 번도 안 열어 봤나 (붓 점).
static func fresh() -> bool:
	return not GameSettings.hints_seen.has(SEEN)


## 제목 자리: 갈래 단추 둘 + (전장 갈래면) 안내 한 줄. 원정 보기나 곁 모드가 없는 판은 예전 제목.
static func draw(s: StageSelect, vp: Vector2) -> void:
	var top := s.card_rect(0).position.y
	var room := StageSelectRush.left_of(vp, top) if StageSelectRush.shown() and not s.expedition else vp.x  # 시험판 '대장 바로' 단추 옆까지만
	if shown(s):
		for i in 2:
			_tab(s, rect(vp, i, top), i)
	else:
		var head := Loc.t("원정 · %s의 전장") % Loc.t(s.view_hero.display_name) if s.expedition else "전장"
		var px := UiStyle.fit_px(UiStyle.TITLE_FONT, head, 60 if not s.expedition else 48, (minf(room, vp.x) - vp.x * 0.5) * 2.0 - 24.0, 30)  # 영어 제목이 옆 단추에 닿지 않게
		UiStyle.text(s, UiStyle.TITLE_FONT, Vector2(0, top - 70), head, px, UiStyle.GOLD, vp.x)
		UiStyle.gold_rule(s, Vector2(vp.x * 0.5, top - 53), minf(vp.x * 0.3, room - vp.x * 0.5))
	if not side_on(s):
		StageSelectHead.draw_hint(s, Vector2(0, top - StageSelect.HINT_UP), room, vp.x)


static func _tab(s: StageSelect, r: Rect2, i: int) -> void:
	var on := (i == 1) == side
	var down := s.press_what() == WHAT_STAGES - i
	if down:
		UiStyle.press_panel(s, r, true)
	else:
		UiStyle.panel(s, r, ON_FILL if on else UiStyle.LACQUER, UiStyle.GOLD if on else UiStyle.GOLD_DIM)
	var word := Loc.t(NAMES[i])
	var px := UiStyle.fit_px(UiStyle.TITLE_FONT, word, PX, r.size.x - 48.0, 20)
	UiStyle.text(s, UiStyle.TITLE_FONT, r.position + Vector2(0, r.size.y * 0.5 + px * 0.34), word, px, ON_INK if on else UiStyle.GOLD_DIM, r.size.x)
	if i == 1 and fresh():
		var w := UiStyle.TITLE_FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		Ink.blob(s, Vector2(r.get_center().x + w * 0.5 + 15.0, r.position.y + 28.0), 7.5, ON_INK, 1.7, 0.2)
