class_name StageWait
extends CanvasLayer
## 고른 전장을 뒤에서 읽는 동안 덮는 화면 (29판 검토): 목록 위에 "전장을 여는 중"을 띄우고, 누름을 모두 여기서 먹는다.
## 전에는 목록만 귀를 막아, 톱니나 뒤로 가기로 설정이 열렸다 — 열린 채 판이 시작되면 설정을 닫을 때 판이 멈춘 채로 남았다.
## Main의 맨 끝 자식이라 _input을 가장 먼저 받는다. 안드로이드 뒤로 가기는 누름이 아니라 BackKey가 on()을 묻는다.

const NODE := ^"StageWait"
const TEXT := "전장을 여는 중입니다"
const TEXT_PX := 46
const DIM := Color(0.04, 0.035, 0.03, 0.62)
## 가운뎃점 셋이 차례로 밝아지는 빠르기 (한 바퀴 초)와 사이 (px).
const DOT_LOOP := 1.2
const DOT_GAP := 34.0
## 글과 점 뒤 먹 판: 필살 글 뒤 판과 같은 붓 번짐·같은 색 (BigBeatCueView._plate).
const PLATE := Color(0.02, 0.02, 0.04, 0.8)

var _view: Control
var _t := 0.0


static func begin(main: Node) -> StageWait:
	var w := StageWait.new()
	w.name = String(NODE)
	main.add_child(w)
	return w


static func on(main: Node) -> bool:
	return main.has_node(NODE)


## 바로 떼어 낸다 (다음 줄에서 판이나 목록이 열린다).
func finish() -> void:
	get_parent().remove_child(self)
	queue_free()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10  # 목록(HUD 1) 위
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_paint)
	add_child(_view)


func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_t += delta
	_view.queue_redraw()


func _paint() -> void:
	var vp := _view.size
	_view.draw_rect(Rect2(Vector2.ZERO, vp), DIM)
	var y := vp.y * 0.5
	var px := UiStyle.fit_px(UiStyle.TITLE_FONT, Loc.t(TEXT), TEXT_PX, vp.x - 64.0, 24)
	for i in 2:  # 두 번 겹쳐: 뒤의 전장 이름이 비치지 않게
		InkPlate.paint(_view, InkPlate.around(vp.x * 0.5, y, px, 2, InkPlate.wide_of(Loc.t(TEXT), px), 52.0 / px), PLATE)
	UiStyle.text(_view, UiStyle.TITLE_FONT, Vector2(0, y), TEXT, px, UiStyle.PAPER, vp.x)
	for i in 3:  # 살아 있다는 표시: 점이 차례로 밝아진다
		var lit := 0.5 + 0.5 * cos(TAU * (_t / DOT_LOOP - i / 3.0))
		UiStyle.text(_view, UiStyle.TITLE_FONT, Vector2((i - 1) * DOT_GAP, y + 52.0), "·", TEXT_PX, Color(UiStyle.GOLD, 0.25 + 0.75 * lit), vp.x)
