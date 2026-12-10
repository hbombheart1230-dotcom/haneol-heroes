class_name LanguagePick
extends Control
## 처음 켤 때 한 번: 화면 글 언어 고르기 (한국어 · English). 기기 언어로 미리 골라 두고(Loc.default_for), 확인을 누르면 picked.
## 글은 두 언어를 함께 적어 번역을 거치지 않는다. 나중에 바꾸기는 설정의 "언어" 줄.

signal picked(code: String)

const CHOICES: Array[String] = [Loc.KO, Loc.EN]
const NAMES := {Loc.KO: "한국어", Loc.EN: "English"}
const TITLE := "언어 · Language"
const OK_TEXT := "확인 · OK"

## 지금 골라 둔 언어.
var choice: String = Loc.KO
var _press := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()


func open(preselect: String) -> void:
	choice = preselect if CHOICES.has(preselect) else Loc.KO
	_press = false
	show()
	queue_redraw()


func is_open() -> bool:
	return visible


func _vp() -> Vector2:
	return size if size.x > 0.0 else get_viewport_rect().size


func choice_rect(i: int) -> Rect2:
	var vp := _vp()
	var w := minf(vp.x - 96.0, 460.0)
	return Rect2((vp.x - w) * 0.5, vp.y * 0.5 - 130.0 + i * 120.0, w, 96.0)


func ok_rect() -> Rect2:
	var vp := _vp()
	return Rect2(vp.x * 0.5 - 150.0, vp.y * 0.5 + 150.0, 300.0, 84.0)


## 누름 처리 (시험에서 직접 부른다). 손을 뗄 때 고른다.
func handle_touch(pos: Vector2, pressed: bool) -> void:
	if not visible:
		return
	if pressed:
		_press = true
		return
	if not _press:
		return
	_press = false
	for i in CHOICES.size():
		if choice_rect(i).has_point(pos):
			choice = CHOICES[i]
			queue_redraw()
			return
	if ok_rect().has_point(pos):
		hide()
		picked.emit(choice)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		handle_touch(t.position, t.pressed)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := event as InputEventMouseButton
		handle_touch(m.position, m.pressed)
	get_viewport().set_input_as_handled()


func _draw() -> void:
	if not visible:
		return
	var vp := _vp()
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 1))
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(0, vp.y * 0.5 - 200.0), TITLE, 56, UiStyle.GOLD, vp.x)
	for i in CHOICES.size():
		var code := CHOICES[i]
		var on := code == choice
		var r := choice_rect(i)
		UiStyle.panel(self, r, UiStyle.LACQUER_RED if on else UiStyle.LACQUER, UiStyle.GOLD if on else UiStyle.GOLD_DIM)
		UiStyle.text(self, UiStyle.BODY_FONT, r.position + Vector2(0, 62), NAMES[code], 44,
			UiStyle.GOLD if on else Color(UiStyle.PAPER, 0.6), r.size.x)
	UiStyle.button(self, ok_rect(), OK_TEXT, 40)
