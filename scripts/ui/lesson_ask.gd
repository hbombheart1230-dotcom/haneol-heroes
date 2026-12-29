class_name LessonAsk
extends Control
## 판 시작 물음 (지난 판의 가르침, 2026-12-04 사용자 "시작할 때 먼저 패를 받으시겠습니까? 몇 장 받을지도 고르게"):
## 첫 물결 전에 게임을 멈추고 묻는다. 단추는 오른쪽 아래 엄지 자리에 세로로: '받지 않기'·'1장'…'max_n장' (받을 수 있는 수까지만).
## 눌렀다 같은 단추에서 떼면 고른다. 열린 직후 잠깐은 누름을 받지 않는다 (판 시작 손가락 잘못 누름 방지).
## 붓 그림만 (먹 번짐 바탕·금빛 붓 획 밑줄), 붉은색 없음 (적 예고 전용). 고르는 규칙은 RunOffers.ask_lesson.

signal answered(count: int)

## 시뮬·자동 플레이: 묻지 않고 늘 다 받는다 (측정 그대로).
static var auto_take_all: bool = false

@export var button_size: Vector2 = Vector2(260, 88)
@export var button_gap: float = 18.0
## 오른쪽·아래 여백 (화면 px, 720 폭 기준).
@export var margin: Vector2 = Vector2(28, 64)
@export var input_delay: float = 0.5
@export var dim: float = 0.72
@export var label_px: int = 34

var max_n: int = 0
var _age: float = 0.0
var _press_index := -1
var _press_button := -1
var _was_paused := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.fill(self)
	hide()


func open(p_max: int) -> void:
	max_n = maxi(p_max, 0)
	if auto_take_all or max_n <= 0:
		_answer.call_deferred(max_n)
		return
	_age = 0.0
	_press_index = -1
	_press_button = -1
	if is_inside_tree():
		_was_paused = get_tree().paused
		get_tree().call_group(TouchController.GROUP, &"drop_pending_release")
		get_tree().paused = true
	show()
	queue_redraw()


func is_open() -> bool:
	return visible


## 단추 글: 0 = 받지 않기, k = k장.
func label_of(i: int) -> String:
	return DefeatLesson.NO_LABEL if i == 0 else Loc.t("%d장") % i


## i번 단추 (0 = 받지 않기 맨 위 … max_n장 맨 아래, 오른쪽 아래 구석).
func button_rect(i: int) -> Rect2:
	var vp := _vp()
	var from_bottom := max_n - i
	var pos := vp - margin - button_size - Vector2(0.0, from_bottom * (button_size.y + button_gap))
	return Rect2(pos, button_size)


func button_at(pos: Vector2) -> int:
	for i in max_n + 1:
		if button_rect(i).has_point(pos):
			return i
	return -1


func accepting() -> bool:
	return visible and _age >= input_delay


## 누름 처리 (시험에서 직접 부른다). 열려 있으면 모든 누름을 먹는다 (true).
func handle_touch(index: int, pos: Vector2, pressed: bool) -> bool:
	if not visible:
		return false
	if pressed:
		if accepting() and _press_index == -1:
			_press_index = index
			_press_button = button_at(pos)
			queue_redraw()
		return true
	if index != _press_index:
		return true
	var b := _press_button
	_press_index = -1
	_press_button = -1
	if b >= 0 and button_at(pos) == b:
		choose(b)
	queue_redraw()
	return true


## k장을 고른다 (0 = 받지 않기). 닫고 멈춤을 되돌린 뒤 알린다.
func choose(k: int) -> void:
	if not visible:
		return
	hide()
	if is_inside_tree():
		get_tree().paused = _was_paused
		get_tree().call_group(TouchController.GROUP, &"cancel_all")  # 멈춘 동안 뗀 손가락은 안 들어왔다 (18.2 보고)
	_answer(clampi(k, 0, max_n))


func _answer(k: int) -> void:
	answered.emit(k)


func step(real_delta: float) -> void:
	_age += real_delta


func _vp() -> Vector2:
	return size if size.x > 0.0 else get_viewport_rect().size


func _process(delta: float) -> void:
	if visible:
		step(delta / maxf(Engine.time_scale, 0.001))  # 늘 실제 시간 (느린 시간 직후 열려도)
		queue_redraw()


func _input(event: InputEvent) -> void:
	var used := false
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		used = handle_touch(t.index, t.position, t.pressed)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := event as InputEventMouseButton
		used = handle_touch(1000, m.position, m.pressed)
	elif event is InputEventScreenDrag and visible:
		used = true
	if used:
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if not visible:
		return
	var vp := _vp()
	var k := clampf(_age / 0.25, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, dim * k))
	_draw_head(vp, k)
	for i in max_n + 1:
		_draw_button(button_rect(i), label_of(i), i == _press_button, k)


func _draw_head(vp: Vector2, k: float) -> void:
	_draw_lines(vp, k, DefeatLesson.HEADLINE, DefeatLesson.QUESTION, Loc.t("연달아 진 만큼, %d장까지") % max_n)


## 물음 세 줄: 머리말, 큰 물음, 작은 한 줄.
func _draw_lines(vp: Vector2, k: float, head: String, question: String, note: String) -> void:
	var y := vp.y * 0.44  # 전장 이름 띠(위 30% 언저리) 아래
	UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, y), head, 34, Color(UiStyle.PAPER, k), vp.x, Color(0, 0, 0, 0.9 * k), 6)
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(0, y + 72), question, 50, Color(UiStyle.GOLD, k), vp.x, Color(0, 0, 0, 0.9 * k), 8)
	UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, y + 128), note, UiStyle.BODY_PX, Color(UiStyle.PAPER, 0.8 * k), vp.x,
		Color(0, 0, 0, 0.9 * k), 5)


## 붓 단추: 먹 번짐 바탕 + 아래 금빛 붓 획, 한지색 글 (누르는 동안 금빛).
func _draw_button(r: Rect2, label: String, down: bool, k: float) -> void:
	InkPaint.wash_rect(self, r.grow(10.0), Color(0.05, 0.05, 0.07, 0.88 * k))
	var ly := r.end.y - 12.0
	InkPaint.along(self, InkPaint.STROKE, Vector2(r.position.x + 14.0, ly), Vector2(r.end.x - 10.0, ly), 16.0, Color(UiStyle.GOLD, (0.95 if down else 0.7) * k))
	var px := UiStyle.fit_px(UiStyle.BODY_FONT, label, label_px, r.size.x - 16.0)
	UiStyle.text(self, UiStyle.BODY_FONT, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + px * 0.36), label, px,
		Color(UiStyle.GOLD if down else UiStyle.PAPER, k), r.size.x, Color(0, 0, 0, 0.9 * k), 6)
