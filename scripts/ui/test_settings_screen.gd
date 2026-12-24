class_name TestSettingsScreen
extends Control
## 시험판 설정 (18.1, 설정 화면 아래 '시험' 단추로 연다 — 디버그 빌드만): 열림 한 줄 세 단계(ReleaseLookMode: 모두 열기 → 출시판처럼 안 삼/삼, 12-23) + 옛 열림 기록 지우기 +
## 손맛 비교 스위치(TestToggles, data/feel/test_toggles.tres 후보마다 한 줄, 누르면 다음 값). 고른 값은 다음 판 시작에 적용·저장.
## 설정 화면의 자식이라 열려 있는 동안 설정 화면은 입력을 받지 않는다 (CreditsScreen과 같은 틀).

signal closed

## 줄 간격: 넉넉하면 86, 후보가 늘어 닫기 단추에 닿으면 그 위까지 나눠 줄인다 (13개 넘어 720×1280에서 겹쳤다).
const ROW_STEP := 86.0
const TOP := 176.0  # 부제(160) 바로 밑 — 줄이 20개(모두 열기 더함)여도 줄 높이 44 이상

var _press_index := -1
var _cleared_legacy := false
var worn: RushWorn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.fill(self)
	worn = RushWorn.new()
	add_child(worn)
	hide()


func open() -> void:
	_press_index = -1
	_cleared_legacy = false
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


## 줄 수: 열림(세 단계) · 옛 열림 기록 지우기 2 + 후보.
const FIXED := 2
const WIDE_VALUE := 340.0  # 열림 줄 값 단추는 '출시판처럼 (안 삼)'이 들어가게 넓게


func row_count() -> int:
	return FIXED + _worn() + TestToggles.items().size()


## 대장 바로 판에서만 한 줄 더: 입은 패 보기 (RushWorn, 줄 번호 FIXED)
func _worn() -> int:
	return 1 if RushWorn.available() else 0


func row_rect(i: int) -> Rect2:
	var vp := _vp()
	var step := row_step()
	return Rect2(40.0, TOP + i * step, vp.x - 80.0, step - 4.0)


func row_step() -> float:
	return minf(ROW_STEP, (close_rect().position.y - 16.0 - TOP) / maxf(row_count(), 1.0))


func value_rect(i: int) -> Rect2:
	var r := row_rect(i)
	var w := WIDE_VALUE if i == 0 else 200.0
	return Rect2(r.end.x - w, r.position.y + 6.0, w, r.size.y - 12.0)


func close_rect() -> Rect2:
	var vp := _vp()
	return Rect2(vp.x * 0.5 - 130.0, vp.y - 124.0, 260.0, 90.0)


func label_of(i: int) -> String:
	if i == 0:
		return "열림"
	if i == 1:
		return "옛 열림 기록 지우기"
	if _worn() == 1 and i == FIXED:
		return "입은 패"
	return String(TestToggles.items()[i - FIXED - _worn()].get("label", ""))


func value_of(i: int) -> String:
	if i == 0:
		return ReleaseLookMode.text()
	if i == 1:
		return "지움" if _cleared_legacy else "지우기"
	if _worn() == 1 and i == FIXED:
		return "보기"
	var it: Dictionary = TestToggles.items()[i - FIXED - _worn()]
	return TestToggles.value_text(it, TestToggles.chosen(it))


func press(i: int) -> void:
	if i == 0:
		ReleaseLookMode.cycle()  # 기록은 그대로, 열림 판정만 (OpenAll·PurchaseLockTest)
	elif i == 1:
		if not SaveBackup.ensure(GameSettings.settings_path):  # 디스크 파일 그대로 사본 (먼저 저장하지 않음). 복사 실패면 지우지 않는다
			return
		DifficultyUnlock.drop_whole_open()  # 옛 저장의 '전장 통째' 열림만 지우고 칸마다 연 것은 이긴 기록에서 다시 센다
		GameSettings.save_settings()
		_cleared_legacy = true
	elif _worn() == 1 and i == FIXED:
		if worn:
			worn.open()  # 멈춤 화면 위에 입은 패 (누르면 닫음)
	else:
		TestToggles.cycle(TestToggles.items()[i - FIXED - _worn()])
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
	if not visible or (worn != null and worn.is_open()):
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
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.05, 0.04, 0.04))  # 밑의 설정 글이 비쳐 겹쳐 읽히지 않게
	UiStyle.panel(self, Rect2(Vector2.ZERO, vp), UiStyle.LACQUER, UiStyle.GOLD)
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(0, 110), "시험 설정", 60, UiStyle.GOLD, vp.x)
	UiStyle.text(self, UiStyle.BODY_FONT, Vector2(0, 160), "시험판에만 있음 · 값은 다음 판부터", 24, Color(UiStyle.PAPER, 0.7), vp.x)
	for i in row_count():
		var r := row_rect(i)
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + 11.0), label_of(i), 30, UiStyle.PAPER)
		UiStyle.button(self, value_rect(i), value_of(i), 30)
	UiStyle.button(self, close_rect(), "닫기", 40)
