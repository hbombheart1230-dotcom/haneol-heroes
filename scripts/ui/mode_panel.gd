class_name ModePanel
extends Control
## 곁 모드 고르기 (전장 고르기 위에 펼치는 칸, RecordScroll과 같은 결): 준비된 모드마다 패 하나 —
## 이름, 한 줄 설명, 이 영웅의 으뜸 기록. 패를 누르면 그 모드로, 칸 밖을 누르면 닫힌다. 새 화면 층이 아니라 전장 고르기 위의 칸.
## 자료는 SideMode·SideModeData·SideRecords. 그리기는 UiStyle (붓 결 칸·단추).

## 전장이 정해진 모드를 골랐다 (끝없는 싸움): 그 전장 id. 전장 고르기가 평소 전장처럼 시작한다.
signal stage_picked(id: StringName)
## 제 흐름이 있는 모드를 골랐다 (적장 사냥): 부른 쪽이 그 흐름을 시작한다.
signal flow_picked(mode: StringName)
## 전체판에서 열리는 모드를 눌렀다: 구매 창에 띄울 글.
signal buy_asked(why: String)

const W := 664.0
## 패 높이·글씨: 앞의 1.6배·1.4배 (사용자 12-24 "너무 칸이 작다").
const CARD_H := 269.0
const GAP := 18.0
const HEAD_H := 96.0
const TITLE_PX := 53
const BLURB_PX := 28
const RECORD_PX := 31
const LOCK_PX := 25
## 패 뒤 그림을 누르는 어둠 (글이 읽히게) · 잠긴 패는 더 어둡게.
const ART_SHADE := 0.42
const ART_SHUT := 0.24

var hero: HeroData
var modes: Array[SideModeData] = []
var _press := -1
## 단추에서 짚고 온 모드 (금빛 테 한 겹 더). 없으면 -1.
var focus := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()


func open(h: HeroData, at: int = -1) -> void:
	hero = h
	focus = at
	modes = SideMode.shown()
	_press = -1
	show()
	queue_redraw()


func paper_rect() -> Rect2:
	var h := HEAD_H + (CARD_H + GAP) * maxi(modes.size(), 1) + 24.0
	return Rect2(size.x * 0.5 - W * 0.5, size.y * 0.5 - h * 0.5, W, h)


func card_rect(i: int) -> Rect2:
	var p := paper_rect()
	return Rect2(p.position.x + 20.0, p.position.y + HEAD_H + i * (CARD_H + GAP), W - 40.0, CARD_H)


func card_at(pos: Vector2) -> int:
	for i in modes.size():
		if card_rect(i).has_point(pos):
			return i
	return -1


## 이 영웅의 으뜸 기록 한 줄 (없으면 "아직 기록 없음"). 난이도마다 따로인 모드는 지금 고른 난이도 것.
func record_line(d: SideModeData) -> String:
	var level := DifficultyList.get_default().level_of(GameSettings.difficulty_id)
	var rec := SideRecords.best(d.id, hero.id, level) if hero else {}
	return Loc.t("으뜸: %s") % d.line_for(rec) if not rec.is_empty() else Loc.t("아직 기록 없음")


## 패 아래 한 줄: 잠겼으면 왜, 맛보기만 열렸으면 몇 칸까지.
func lock_line(d: SideModeData) -> String:
	if SideMode.locked(d.id):
		return Loc.t("전체판에서 열림")
	if SideMode.step_locked(d.id, d.free_steps):
		return Loc.t("%d번째까지 열림 · 그 뒤는 전체판") % d.free_steps
	return ""


## 늘 true (밑의 전장 패가 눌리지 않게). 뗄 때: 누른 패면 고르고, 칸 밖이면 닫는다.
func handle_touch(pos: Vector2, pressed: bool) -> bool:
	if pressed:
		_press = card_at(pos)
		queue_redraw()
		return true
	var was := _press
	_press = -1
	queue_redraw()
	if was >= 0 and card_at(pos) == was:
		pick(was)
	elif was < 0 and not paper_rect().has_point(pos):
		hide()
	return true


func pick(i: int) -> void:
	var d := modes[i]
	Feedback.ui()
	if SideMode.locked(d.id):
		buy_asked.emit(Loc.t("%s은 전체판에서 열립니다") % Loc.t(d.title))
		return
	if not SideMode.start(d.id, hero):
		return
	hide()
	var st := d.stage_for(hero.id)
	if st != &"":
		stage_picked.emit(st)
	else:
		flow_picked.emit(d.id)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))
	var p := paper_rect()
	UiStyle.panel(self, p)
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(p.position.x, p.position.y + 62.0), hero.display_name if hero else "", 40, UiStyle.GOLD, W)
	UiStyle.gold_rule(self, Vector2(p.get_center().x, p.position.y + 78.0), W * 0.3)
	for i in modes.size():
		_card(i)


## 순수: 그림에서 패 모양(가로세로 비)으로 잘라 쓸 자리 — 너비는 다, 높이는 focus를 가운데로.
static func art_src(tex_size: Vector2, card: Vector2, focus_y: float) -> Rect2:
	var h := minf(tex_size.x * card.y / maxf(card.x, 1.0), tex_size.y)
	return Rect2(0.0, clampf(tex_size.y * focus_y - h * 0.5, 0.0, tex_size.y - h), tex_size.x, h)


func _card(i: int) -> void:
	var d := modes[i]
	var r := card_rect(i)
	var shut := SideMode.locked(d.id)
	var gold := UiStyle.GOLD_DIM if shut else UiStyle.GOLD
	UiStyle.press_panel(self, r, _press == i, gold)
	if d.art:
		var k := (ART_SHUT if shut else ART_SHADE) * (0.75 if _press == i else 1.0)
		var inner := r.grow(-8.0)
		draw_texture_rect_region(d.art, inner, art_src(d.art.get_size(), inner.size, d.art_focus), Color(k, k, k))
		draw_rect(Rect2(inner.position.x, inner.position.y + inner.size.y * 0.42, inner.size.x, inner.size.y * 0.58), Color(0, 0, 0, 0.35))  # 설명·기록 줄 밑
	if focus == i and not shut:
		for k in 2:
			draw_rect(r.grow(4.0 + k * 4.0), Color(UiStyle.GOLD, 0.3 - k * 0.12), false, 4.0)
	var x := r.position.x + 16.0
	var w := r.size.x - 32.0
	var y := r.position.y
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(x, y + 82.0), d.title, UiStyle.fit_px(UiStyle.TITLE_FONT, d.title, TITLE_PX, w, 30), gold, w)
	UiStyle.text(self, UiStyle.BODY_FONT, Vector2(x, y + 136.0), d.blurb, UiStyle.fit_px(UiStyle.BODY_FONT, d.blurb, BLURB_PX, w, 18), Color(UiStyle.PAPER, 0.9), w,
		Color(0, 0, 0, 0.75), 5)
	var rec := record_line(d)
	UiStyle.text(self, UiStyle.BODY_FONT, Vector2(x, y + 190.0), rec, _fit(rec, RECORD_PX, w), Color(UiStyle.PAPER, 0.98), w, Color(0, 0, 0, 0.75), 5)
	var lock := lock_line(d)
	if lock != "":
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(x, y + 236.0), lock, _fit(lock, LOCK_PX, w), Color(UiStyle.GOLD, 0.9), w, Color(0, 0, 0, 0.75), 5)


## 긴 줄은 한 줄에 들어가게 줄인다 (기록 줄은 한글도 길다: fit_px는 영어에서만 줄인다).
static func _fit(s: String, px: int, w: float) -> int:
	var got := UiStyle.BODY_FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return px if got <= w else maxi(int(px * w / got), 16)
