class_name SettingsScreen
extends Control
## 설정 화면 (톱니 단추로 연다): 효과음·음악 크기(밀대), 타격 진동·이야기·스킬 단추·처음 만나면 알림(켬/끔), 닫기, 전장 나가기(판 중)·끝내기(판 전).
## 바뀌면 바로 저장하고 changed를 알린다. 열려 있는 동안 게임은 멈춘다 (닫으면 원래대로).
## 나가기는 한 번 더 묻고 exit_confirmed(exit_mode)를 알린다. 무엇을 할지는 StartFlow가 정한다
## (판 중: 전장 목록으로, 첫 화면·이야기·영웅·전장 고르기: 앱 끝내기). opened 때 exit_mode를 정해 둔다.

signal changed
signal closed
signal opened
signal exit_confirmed(mode: StringName)

const ALL_ROWS: Array[StringName] = [&"sfx", &"music", &"vocals", &"haptics", &"story", &"skill_button", &"dash_sense", &"charge_start", &"enemy_hp", &"combo_text", &"stats", &"tutorial", &"tips", &"language"]
## 이 판에 보이는 줄: 출시 판에는 "개발 수치"가 없다 (12-24).
static var ROWS: Array[StringName] = rows_for(OS.is_debug_build())
const LABELS := {&"sfx": "효과음", &"music": "음악", &"vocals": "노랫소리", &"haptics": "타격 진동", &"story": "이야기",
	&"skill_button": "기술 단추", &"dash_sense": "내닫기 감도", &"charge_start": "기 모으기 시작", &"enemy_hp": "적 체력", &"combo_text": "연타 글씨", &"stats": "개발 수치", &"tutorial": "조작 안내", &"tips": "처음 만나면 알림", &"language": "언어"}
const ROW_STEP := 68.0  # 한 줄짜리 줄의 가장 큰 높이 (낮은 화면은 row_step이 줄인다)
const SIDE_W := 126.0  # "만든 이들" 양옆 작은 단추 (기록 보내기·시험) 폭
const CREDITS_MIN_W := 180.0  # "만든 이들" 글자가 들어가는 가장 좁은 폭
## 켬/끔 대신 여러 값을 도는 줄과 그 글자.
const CYCLES := {&"language": ["한국어", "English"]}
## 나란한 다섯 단추 줄 (SettingsSense, 값은 InputSensitivity, 사용자 12-25). 다른 줄보다 높다.
const SENSE_ROWS: Array[StringName] = [&"dash_sense", &"charge_start"]
const SLIDERS: Array[StringName] = [&"sfx", &"music"]
## 나가기 방식별 [단추 글, 확인 물음 두 줄].
const EXIT_TEXT := {&"title": ["전장 나가기", "이 전장을 그만두고", "전장 목록으로 돌아갈까요?"],
	&"quit": ["끝내기", "끝낼까요?", ""],
	&"replay": ["다시 보기", "여는 영상과 한얼 이야기를", "다시 볼까요?"]}
## 판 중 "이야기 다시 보기"는 그 판을 그만둔다 (첫 화면부터 다시).
const REPLAY_IN_RUN := ["다시 보기", "이 전장을 그만두고", "이야기를 다시 볼까요?"]

## &"title"(전장 목록으로 — 이름은 옛 그대로) 또는 &"quit"(앱 끄기).
var exit_mode: StringName = &"title"

var _was_paused := false
var _drag_row: StringName = &""
var _press_index := -1
## 나가기를 한 번 누르고 확인을 기다리는 중.
var _confirming := false
## 확인을 기다리는 것이 "이야기 다시 보기"인지 (사용자 12-07, 아니면 나가기 = exit_mode).
var _replaying := false
## "만든 이들" (출처·저작권 고지): 맨 아래 단추로 연다. 열려 있는 동안 입력은 그쪽이 받는다.
var credits: CreditsScreen
## 시험판 설정 (맞은 까닭·손맛 비교 스위치): 맨 아래 왼쪽 '시험' 단추로 연다 (디버그 빌드만).
var tests: TestSettingsScreen
## "기록 보내기" 단추 글 (못 보내면 다음에 열 때까지 까닭을 보인다).
var _share_text := FrameLogShare.LABEL


static func rows_for(debug: bool) -> Array[StringName]:
	return ALL_ROWS.filter(func(row: StringName) -> bool: return debug or row != &"stats")


func _ready() -> void:
	add_to_group(FrenzyFreeze.SCREENS)  # 광폭 멈춤이 이 화면이 열린 동안엔 풀지 않게
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	credits = CreditsScreen.new()
	add_child(credits)
	tests = TestSettingsScreen.new()
	add_child(tests)
	hide()


func open() -> void:
	if visible:
		return
	_was_paused = get_tree().paused
	get_tree().paused = true
	_drag_row = &""
	_press_index = -1
	_confirming = false
	_replaying = false
	_share_text = FrameLogShare.LABEL
	credits.close()
	tests.close()
	show()
	opened.emit()
	queue_redraw()


func close() -> void:
	if not visible:
		return
	credits.close()
	tests.close()
	hide()
	get_tree().paused = _was_paused
	closed.emit()


func is_open() -> bool:
	return visible


## 안드로이드 뒤로 가기: 닫혀 있으면 연다 (판은 멈춤), 나가기 확인 중이면 확인만 거두고, 열려 있으면 닫는다.
## 앱은 뒤로 가기로 꺼지지 않는다 (끝내기는 설정의 "끝내기" → "끝낼까요?" 확인으로만).
func back() -> void:
	if not visible:
		open()
	elif credits.is_open():
		credits.close()
	elif tests.is_open():
		tests.close()
	elif _confirming:
		_confirming = false
		queue_redraw()
	else:
		close()


func _vp() -> Vector2:
	return size if size.x > 0.0 else get_viewport_rect().size


func panel_rect() -> Rect2:
	var vp := _vp()
	var w := minf(vp.x - 48.0, 620.0)
	var h := 150.0 + row_y(ROWS.size()) + 146.0
	return Rect2((vp.x - w) * 0.5, (vp.y - h) * 0.5, w, h)


## 한 줄짜리 줄의 높이: 감도 두 줄이 커진 만큼 화면이 낮으면 줄여 720×1280에 다 들어가게.
func row_step() -> float:
	var room := _vp().y - 24.0 - 150.0 - 146.0 - SENSE_ROWS.size() * SettingsSense.ROW_H
	return clampf(floorf(room / (ROWS.size() - SENSE_ROWS.size())), 52.0, ROW_STEP)


## i번째 줄이 첫 줄에서 내려온 거리.
func row_y(i: int) -> float:
	var step := row_step()
	var y := 0.0
	for k in i:
		y += SettingsSense.ROW_H if SENSE_ROWS.has(ROWS[k]) else step
	return y


func row_rect(i: int) -> Rect2:
	var p := panel_rect()
	var h := SettingsSense.ROW_H if SENSE_ROWS.has(ROWS[i]) else row_step()
	return Rect2(p.position.x + 32.0, p.position.y + 150.0 + row_y(i), p.size.x - 64.0, h - 6.0)


## 감도 줄의 k번째 (0~4 = 저장 값) 단추.
func sense_rect(row: StringName, k: int) -> Rect2:
	return SettingsSense.slot(row_rect(ROWS.find(row)), k)


## 밀대가 놓인 줄 영역 (줄 오른쪽 60%).
func slider_rect(i: int) -> Rect2:
	var r := row_rect(i)
	return Rect2(r.position.x + r.size.x * 0.36, r.get_center().y - 7.0, r.size.x * 0.6, 28.0)


func toggle_rect(i: int) -> Rect2:
	var r := row_rect(i)
	var h := minf(58.0, r.size.y)
	return Rect2(r.end.x - 170.0, r.get_center().y - h * 0.5, 170.0, h)


func close_rect() -> Rect2:
	var p := panel_rect()
	return Rect2(p.get_center().x - 260.0, p.end.y - 142.0, 250.0, 80.0)  # 아래는 "만든 이들" 단추 자리


## 맨 아래 "만든 이들" 단추 (출처·저작권 고지 화면).
func credits_rect() -> Rect2:
	var p := panel_rect()
	var w := clampf(p.size.x - 2.0 * (SIDE_W + 20.0), CREDITS_MIN_W, 320.0)  # 좁은 화면: 양옆 작은 단추와 안 겹치게 줄임
	return Rect2(p.get_center().x - w * 0.5, p.end.y - 56.0, w, 46.0)


## "만든 이들" 오른쪽 작은 "기록 보내기" (디버그 빌드만, FrameLogShare).
func share_rect() -> Rect2:
	var p := panel_rect()
	return Rect2(p.end.x - 12.0 - SIDE_W, p.end.y - 56.0, SIDE_W, 46.0)


## "만든 이들" 왼쪽 작은 "시험" 단추 (시험판만): 모두 열기·손맛 비교 스위치 화면 (TestSettingsScreen — 줄 12개가 꽉 차 따로).
func test_rect() -> Rect2:
	var p := panel_rect()
	return Rect2(p.position.x + 12.0, p.end.y - 56.0, SIDE_W, 46.0)


## "이야기" 줄의 작은 "다시 보기" (줄 이름 바로 오른쪽 — 줄 가운데는 켬·끔으로 남게): 여는 영상 + 한얼 이야기를 다시 (확인 뒤 첫 화면부터).
func replay_rect() -> Rect2:
	var i := ROWS.find(&"story")
	var r := row_rect(i)
	var t := toggle_rect(i)
	return Rect2(r.position.x + 118.0, t.position.y + 6.0, minf(140.0, r.size.x * 0.5 - 130.0), t.size.y - 12.0)


func exit_rect() -> Rect2:
	var c := close_rect()
	return Rect2(c.end.x + 20.0, c.position.y, c.size.x, c.size.y)


## 나가기 확인 상자와 그 안의 [전장 나가기 또는 끝내기]·[취소] (확인 중에는 줄 대신 이것만 받는다).
func confirm_rect() -> Rect2:
	var p := panel_rect()
	return Rect2(p.position.x + 32.0, p.get_center().y - 170.0, p.size.x - 64.0, 300.0)


func confirm_yes_rect() -> Rect2:
	var b := confirm_rect()
	return Rect2(b.get_center().x - 250.0, b.end.y - 110.0, 240.0, 80.0)


func confirm_no_rect() -> Rect2:
	var y := confirm_yes_rect()
	return Rect2(y.end.x + 20.0, y.position.y, y.size.x, y.size.y)


func is_confirming() -> bool:
	return visible and _confirming


func _exit_text(i: int) -> String:
	if _replaying:
		return REPLAY_IN_RUN[i] if exit_mode == &"title" else EXIT_TEXT[&"replay"][i]  # 판 중이면 그 판을 그만둔다
	return EXIT_TEXT.get(exit_mode, EXIT_TEXT[&"title"])[i]


func value_of(row: StringName) -> Variant:
	match row:
		&"sfx": return GameSettings.sfx_volume
		&"music": return GameSettings.music_volume
		&"vocals": return GameSettings.vocals_enabled
		&"haptics": return GameSettings.haptics_enabled
		&"story": return GameSettings.story_enabled
		&"skill_button": return GameSettings.skill_button_enabled
		&"dash_sense": return GameSettings.dash_sense
		&"charge_start": return GameSettings.charge_start
		&"enemy_hp": return GameSettings.enemy_hp_bars
		&"combo_text": return GameSettings.combo_text
		&"stats": return GameSettings.show_stats
		&"tips": return GameSettings.tips_enabled
		&"language": return 1 if Loc.english else 0
		&"tutorial": return GameSettings.tutorial_enabled and not GameSettings.tutorial_seen(GameSettings.hero_id)  # 켬 = 지금 고른 영웅의 안내가 다음 판에 뜬다 (이미 봤으면 꺼진 것으로 보임)
	return null


func set_value(row: StringName, v: Variant) -> void:
	match row:
		&"sfx": GameSettings.sfx_volume = clampf(float(v), 0.0, 1.0)
		&"music": GameSettings.music_volume = clampf(float(v), 0.0, 1.0)
		&"vocals": GameSettings.vocals_enabled = bool(v)
		&"haptics":
			GameSettings.haptics_enabled = bool(v)
			Haptics.pulse(60, 0.7)  # 켜면 바로 한 번 떨려서 알려 준다
		&"story": GameSettings.story_enabled = bool(v)
		&"skill_button": GameSettings.skill_button_enabled = bool(v)
		&"dash_sense": GameSettings.dash_sense = clampi(int(v), 0, InputSensitivity.steps() - 1)  # 다음 누름부터 (TouchController)
		&"charge_start": GameSettings.charge_start = clampi(int(v), 0, InputSensitivity.steps() - 1)  # 다음 누름부터 (SkillGesture)
		&"enemy_hp": GameSettings.enemy_hp_bars = bool(v)
		&"combo_text": GameSettings.combo_text = bool(v)
		&"stats": GameSettings.show_stats = bool(v)
		&"tips": GameSettings.tips_enabled = bool(v)  # 끄면 처음 만난 것 알림 띠가 안 뜬다 (본 목록은 그대로)
		&"language":
			GameSettings.language = LanguagePick.CHOICES[posmod(int(v), LanguagePick.CHOICES.size())]
			Loc.apply(GameSettings.language)
		&"tutorial":
			GameSettings.tutorial_enabled = bool(v)
			if bool(v):
				GameSettings.replay_tutorial(GameSettings.hero_id)  # 다시 켜면 지금 영웅 안내를 다음 판에 한 번 더
	GameSettings.apply_audio()
	GameSettings.save_settings()
	changed.emit()
	queue_redraw()


## 켬/끔 대신 여러 값을 도는 줄 (언어).
func is_cycle(row: StringName) -> bool:
	return CYCLES.has(row)


func cycle_word(row: StringName) -> String:
	return CYCLES[row][int(value_of(row))]


## 누름 처리 (테스트에서 직접 부른다).
func handle_touch(index: int, pos: Vector2, pressed: bool) -> void:
	if not visible:
		return
	if pressed:
		if _press_index != -1:
			return
		_press_index = index
		if _confirming:
			return
		for i in ROWS.size():
			# 누르는 자리: 옆은 손잡이만큼 넓게, 위아래는 제 줄까지만 (낮은 화면은 줄이 좁아 옆 줄 단추를 덮었다)
			var r := row_rect(i).grow_individual(0, 3, 0, 3)
			var s := slider_rect(i)
			if SLIDERS.has(ROWS[i]) and Rect2(s.position.x - 20.0, r.position.y, s.size.x + 40.0, r.size.y).has_point(pos):
				_drag_row = ROWS[i]
				_slide(i, pos)
				break
		return
	if index != _press_index:
		return
	_press_index = -1
	if _drag_row != &"":
		_drag_row = &""
		Feedback.ui()  # 크기 손잡이를 놓으면 그 크기로 한 번 들려준다
		return
	if _confirming or _on_button(pos):
		Feedback.ui_leaving()
	if _confirming:
		if confirm_yes_rect().has_point(pos):
			_confirming = false
			close()
			exit_confirmed.emit(&"replay" if _replaying else exit_mode)
		elif confirm_no_rect().has_point(pos) or not confirm_rect().has_point(pos):
			_confirming = false
			queue_redraw()
		return
	if credits_rect().grow_individual(4, 3, 4, 10).has_point(pos):  # 낮은 단추: 누르는 자리는 틈까지
		credits.open()
		return
	if FrameLogShare.available() and share_rect().grow_individual(4, 3, 12, 10).has_point(pos):
		var why := FrameLogShare.send()
		_share_text = why if why != "" else FrameLogShare.LABEL
		queue_redraw()
		return
	if TestToggles.enabled() and test_rect().grow_individual(12, 3, 4, 10).has_point(pos):
		tests.open()
		return
	if replay_rect().grow_individual(8, 8, 8, 8).has_point(pos):
		_replaying = true
		_confirming = true
		queue_redraw()
		return
	if exit_rect().has_point(pos):
		_replaying = false
		_confirming = true
		queue_redraw()
		return
	if close_rect().has_point(pos) or not panel_rect().has_point(pos):
		close()
		return
	for i in ROWS.size():
		if SENSE_ROWS.has(ROWS[i]):
			var k := SettingsSense.hit(row_rect(i), pos)  # 한 번 누르면 바로 그 단계 (단추 밖은 아무 일 없음)
			if k >= 0:
				set_value(ROWS[i], k)
		elif not SLIDERS.has(ROWS[i]) and row_rect(i).has_point(pos):
			set_value(ROWS[i], int(value_of(ROWS[i])) + 1 if is_cycle(ROWS[i]) else not bool(value_of(ROWS[i])))


## 무언가 일어나는 자리인가 (단추 소리): 단추들·줄·닫기 (바깥 누름도 닫기).
func _on_button(pos: Vector2) -> bool:
	if [credits_rect(), replay_rect(), exit_rect(), close_rect()].any(func(r: Rect2) -> bool: return r.has_point(pos)):
		return true
	if not panel_rect().has_point(pos):
		return true
	return range(ROWS.size()).any(_row_takes.bind(pos))


## i번째 줄의 그 자리가 눌리는 자리인가.
func _row_takes(i: int, pos: Vector2) -> bool:
	if SENSE_ROWS.has(ROWS[i]):
		return SettingsSense.hit(row_rect(i), pos) >= 0
	return not SLIDERS.has(ROWS[i]) and row_rect(i).has_point(pos)


func handle_drag(index: int, pos: Vector2) -> void:
	if visible and index == _press_index and _drag_row != &"":
		_slide(ROWS.find(_drag_row), pos)


func _slide(i: int, pos: Vector2) -> void:
	var s := slider_rect(i)
	set_value(ROWS[i], snappedf(clampf((pos.x - s.position.x) / s.size.x, 0.0, 1.0), 0.05))


func _input(event: InputEvent) -> void:
	if not visible or credits.is_open() or tests.is_open():
		return
	# 먼저 잡아 둔다: "전장 나가기" 확인이면 이 누름 안에서 장면이 바뀌어 이 노드가 트리에서 빠진다.
	var vp := get_viewport()
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		handle_touch(t.index, t.position, t.pressed)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		handle_drag(d.index, d.position)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := event as InputEventMouseButton
		handle_touch(1000, m.position, m.pressed)
	elif event is InputEventMouseMotion:
		handle_drag(1000, (event as InputEventMouseMotion).position)
	vp.set_input_as_handled()


func _draw() -> void:
	SettingsScreenDraw.draw(self)
