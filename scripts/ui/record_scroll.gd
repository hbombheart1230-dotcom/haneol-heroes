class_name RecordScroll
extends Control
## 으뜸 다섯 두루마리 (전장 고르기, 사용자 12-08): 패의 기록 줄을 누르면 그 전장·난이도의 으뜸 다섯이 위아래로 펼쳐진다.
## 줄마다 자리 · 이니셜 · 깬 시간 · 영웅 · 표시(안 맞음). 아무 데나 누르면 말린다. 보기만 (판 밖 성장 없음).
## 붓 그림만: 종이는 붓 획 판(InkPaint.brush_fill), 막대는 붓 획(Ink.stroke).

const W := 580.0
const ROW_H := 62.0
const TITLED_EXTRA := 8.0  # 칭호 둘째 줄이 있는 줄은 아래로 이만큼 더 띄운다 (줄이 붙어 보이지 않게, 12-24)
const OPEN_TIME := 0.28
const PAPER := Color(0.9, 0.84, 0.7, 0.97)
const INK := Color(0.16, 0.11, 0.08)

var stage_id: StringName = &""
var level: int = 0
var title: String = ""
var rows: Array = []
var _t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()


func open(id: StringName, p_level: int, p_title: String = "") -> void:
	stage_id = id
	level = p_level
	title = p_title
	rows = RunRecords.board(id, p_level)
	_t = 0.0
	show()
	queue_redraw()


## 누르면 말린다 (뗄 때). 늘 true (밑의 패가 눌리지 않게).
func handle_touch(pressed: bool) -> bool:
	if not pressed:
		hide()
	return true


func _process(delta: float) -> void:
	if visible and _t < OPEN_TIME:
		_t = minf(_t + delta, OPEN_TIME)
		queue_redraw()


## 다 펼친 종이 칸 (화면 가운데).
func paper_rect() -> Rect2:
	var h := 176.0 + ROW_H * maxi(rows.size(), 1) + _extra(rows.size())
	return Rect2(size.x * 0.5 - W * 0.5, size.y * 0.42 - h * 0.5, W, h)


func _draw() -> void:
	var full := paper_rect()
	var k := 1.0 - pow(1.0 - _t / OPEN_TIME, 3.0)
	var r := Rect2(full.position.x, full.get_center().y - full.size.y * 0.5 * k, W, maxf(full.size.y * k, 1.0))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6 * k))
	InkPaint.brush_fill(self, r.grow_individual(0, -10, 0, -10), PAPER, 0.7, maxi(int(r.size.y / 34.0), 1))  # 촘촘히: 가장자리만 붓 결
	for y in [r.position.y, r.end.y]:  # 위아래 막대
		Ink.stroke(self, Vector2(r.position.x - 24, y), Vector2(r.end.x + 24, y), 16.0, Color(0.24, 0.15, 0.08))
		for x in [r.position.x - 26.0, r.end.x + 26.0]:
			InkPaint.wash(self, Vector2(x, y), 11.0, Color(UiStyle.GOLD, 0.95))
	if k < 0.95:
		return
	var lv := DifficultyLook.of_level(level)
	var head := "%s · %s" % [Loc.t(title), Loc.t(lv.title)] if title != "" and lv else Loc.t(title)
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(r.position.x, r.position.y + 72), "으뜸 다섯", 38, INK, W, Color(0, 0, 0, 0), 0)
	UiStyle.text(self, UiStyle.BODY_FONT, Vector2(r.position.x, r.position.y + 107), head, UiStyle.NOTE_PX, Color(INK, 0.75), W, Color(0, 0, 0, 0), 0)
	if rows.is_empty():
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(r.position.x, r.position.y + 156), "아직 기록이 없다", UiStyle.BODY_PX, INK, W, Color(0, 0, 0, 0), 0)
	for i in rows.size():
		_row(i, rows[i], Vector2(r.position.x + 48.0, r.position.y + 156.0 + ROW_H * i + _extra(i)))


## 앞 n줄 중 칭호가 있는 줄 수 × 더 띄움.
func _extra(n: int) -> float:
	var k := 0
	for i in mini(n, rows.size()):
		k += 1 if str(rows[i].get("n", "")) != "" else 0
	return TITLED_EXTRA * k


func _row(i: int, e: Dictionary, at: Vector2) -> void:
	var no := Color(0, 0, 0, 0)
	UiStyle.text(self, UiStyle.TITLE_FONT, at, "%d" % (i + 1), 34, Color(INK, 0.6), -1, no, 0)
	UiStyle.text(self, UiStyle.TITLE_FONT, at + Vector2(52, 0), str(e.get("i", "")), 36, TitleSeal.color(level).darkened(0.25) if level > 0 else INK, -1, no, 0)
	UiStyle.text(self, UiStyle.BODY_FONT, at + Vector2(170, 0), RunRecords.clock(float(e.get("t", 0.0))), 28, INK, -1, no, 0)
	UiStyle.text(self, UiStyle.BODY_FONT, at + Vector2(270, 0), _hero_name(String(e.get("h", ""))), UiStyle.NOTE_PX, Color(INK, 0.75), -1, no, 0)
	if int(e.get("x", 1)) <= 0:
		StageCardRecord.tag(self, at + Vector2(400, -2), "안 맞음", UiStyle.NOTE_PX, Color(0.34, 0.22, 0.07))
	var tn := Loc.t(str(e.get("n", "")))
	if tn != "":  # 칭호는 이름 아래 한 줄 (12-24, 이 줄의 도장 색은 이 두루마리의 난이도; 긴 이름은 줄여 맞춤)
		StageCardRecord.tag(self, at + Vector2(52, 28), tn, UiStyle.fit_px(UiStyle.BODY_FONT, tn, UiStyle.NOTE_PX, 440.0), TitleSeal.color(level).darkened(0.3))


static func _hero_name(id: String) -> String:
	var path := "res://data/heroes/%s.tres" % id
	if id == "" or not ResourceLoader.exists(path):
		return ""
	return (load(path) as HeroData).display_name
