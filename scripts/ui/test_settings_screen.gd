class_name TestSettingsScreen
extends Control
## 시험판 설정 (18.1, 설정 화면 아래 '시험' 단추로 연다 — 디버그 빌드만): 맞은 까닭 표시 켬/끔(HitCue) +
## 손맛 비교 스위치(TestToggles, data/feel/test_toggles.tres 후보마다 한 줄, 누르면 다음 값). 고른 값은 다음 판 시작에 적용·저장.
## 설정 화면의 자식이라 열려 있는 동안 설정 화면은 입력을 받지 않는다 (CreditsScreen과 같은 틀).

signal closed

## 줄 간격: 넉넉하면 86, 후보가 늘어 닫기 단추에 닿으면 그 위까지 나눠 줄인다 (13개 넘어 720×1280에서 겹쳤다).
## 18.2 (후보 18 + 뒤에 더): 제목·부제를 올리고 닫기를 낮춰 720×1280에서 22줄(후보 21)까지 줄 높이 44 이상.
const ROW_STEP := 86.0
const TOP := 132.0  # 부제(116) 바로 아래

var _press_index := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()


func open() -> void:
	_press_index = -1
	show()
	queue_redraw()


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func is_open() -> bool:
	return visible


func _vp() -> Vector2:
	return size if size.x > 0.0 else get_viewport_rect().size


## 줄 수: 맞은 까닭 1 + 후보.
func row_count() -> int:
	return 1 + TestToggles.items().size()


func row_rect(i: int) -> Rect2:
	var vp := _vp()
	var step := row_step()
	return Rect2(40.0, TOP + i * step, vp.x - 80.0, step - minf(8.0, step * 0.04))


func row_step() -> float:
	return minf(ROW_STEP, (close_rect().position.y - 8.0 - TOP) / maxf(row_count(), 1.0))


func value_rect(i: int) -> Rect2:
	var r := row_rect(i)
	return Rect2(r.end.x - 200.0, r.position.y + 3.0, 200.0, r.size.y - 6.0)


func close_rect() -> Rect2:
	var vp := _vp()
	return Rect2(vp.x * 0.5 - 130.0, vp.y - 110.0, 260.0, 80.0)


func label_of(i: int) -> String:
	return "맞은 까닭 보기" if i == 0 else String(TestToggles.items()[i - 1].get("label", ""))


func value_of(i: int) -> String:
	if i == 0:
		return "켬" if GameSettings.hit_cue else "끔"
	var it: Dictionary = TestToggles.items()[i - 1]
	return TestToggles.value_text(it, TestToggles.chosen(it))


func press(i: int) -> void:
	if i == 0:
		GameSettings.hit_cue = not GameSettings.hit_cue
		GameSettings.save_settings()
	else:
		TestToggles.cycle(TestToggles.items()[i - 1])
	queue_redraw()


func handle_touch(index: int, pos: Vector2, pressed: bool) -> void:
	if not visible:
		return
	if pressed:
		if _press_index == -1:
			_press_index = index
		return
	if index != _press_index:
		return
	_press_index = -1
	if close_rect().has_point(pos):
		close()
		return
	for i in row_count():
		if row_rect(i).has_point(pos):
			press(i)
			return


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		handle_touch(t.index, t.position, t.pressed)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := event as InputEventMouseButton
		handle_touch(1000, m.position, m.pressed)
	get_viewport().set_input_as_handled()


func _draw() -> void:
	if not visible:
		return
	var vp := _vp()
	UiStyle.panel(self, Rect2(Vector2.ZERO, vp), UiStyle.LACQUER, UiStyle.GOLD)
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(0, 72), "시험 설정", 52, UiStyle.GOLD, vp.x)
	UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, 116), "시험판에만 있음 · 값은 다음 판부터", 24, Color(UiStyle.PAPER, 0.7), vp.x)
	for i in row_count():
		var r := row_rect(i)
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + 12.0), label_of(i), 32, UiStyle.PAPER)
		UiStyle.button(self, value_rect(i), value_of(i), 30)
	UiStyle.button(self, close_rect(), "닫기", 40)
