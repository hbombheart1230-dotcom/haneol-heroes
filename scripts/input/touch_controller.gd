class_name TouchController
extends Node
## 화면 터치 이벤트를 이동·대시·스킬 입력으로 나눠 보낸다 (터치 ID 기준).
## - 이동 손가락: 드래그 = 이동, 플릭 = 대시, 제스처 = 스킬 (한 손 조작, 기본)
## - 스킬 버튼(설정에서 켤 때만): 버튼 영역에서 시작한 터치는 스킬 전용
## - 버튼 켜기/끄기 토글: 화면 오른쪽 위
## _unhandled_input을 쓰므로 UI가 먼저 소비한 터치는 여기로 오지 않는다.

## 장면에서 찾는 무리 (SealChoice가 열릴 때 기다리던 발동을 버리려고 찾는다).
const GROUP := &"touch_controller"

@export var player: Player
@export var skill_caster: SkillCaster
## 이동 손가락 제스처로 스킬 사용 (한 손 조작).
@export var gestures_enabled: bool = true
## 스킬 버튼 사용 여부. _ready에서 GameSettings 값으로 덮어쓴다.
@export var skill_button_enabled: bool = false
## 보이는 버튼 반지름 (뷰포트 px).
@export var skill_button_radius: float = 110.0
## 화면 오른쪽 아래 모서리에서 버튼 중심까지 거리 (뷰포트 px).
@export var skill_button_offset: Vector2 = Vector2(170, 300)
## 실제 터치 판정 범위 = 보이는 반지름 × 이 값.
@export var skill_button_hit_scale: float = 1.3
## 버튼 켜기/끄기 토글 영역 (화면 오른쪽 위 기준 크기).

## 손가락 px → 전화기 px (TouchUnit, 누를 때마다 화면 모양에서). touch_input·손짓은 모두 나눈 자리를 받는다.
var touch_unit := 1.0
var touch_input := TouchMoveInput.new()
## 손가락 → 이동 연결 값 (조금만 밀어도 빨리, 방향 전환 쉽게). 비면 TouchMoveInput 기본값.
@export var move_data: TouchMoveData = preload("res://data/input/touch_move.tres")
## 디버그 HUD용 마지막 플릭 방향과 시각.
var last_flick_dir: Vector2 = Vector2.ZERO
var last_flick_time: float = -INF
## 진단용 한 줄: 마지막 대시 판정 결과 (HUD 디버그 표시).
var dash_note: String = ""
## 사용자 결정 11-30: 터치 취소 = 손 떼기. 손짓 모으기 중 기기가 보낸 터치 취소: 잠깐(TouchMoveData.cancel_release_wait) 기다렸다
## 손 떼기처럼 낸다. 그 사이 앱이 포커스를 잃으면(취소가 포커스 알림보다 먼저 와도) 조용히 버린다. 포커스가 없을 때 온 취소도 버린다.
var _cancel_wait := -1.0
var _cancel_index := -1
var _cancel_time := 0.0
var _focused := true
## 이번 이벤트에 쓸 앞 프레임 시각(초), 마지막 _process의 실제 시각.
var _frame_at := -INF
var _live_frame := -INF
## 손가락 기록 (시험판만, TouchLog.attach가 넣는다).
var touch_log: TouchLog
## 적을 찍어 겨눔 고르기 (세종·사임당).
var tap_target := TapTarget.new()
## 판이 멈춘 동안 온 누름·뗌 (광폭 멈춤이 풀릴 때 resume_after_pause가 넣는다).
var pause_log := PauseTouchLog.new()
## 멈춘 동안의 기록을 넣는 중 (그 뗌은 튕김으로 읽지 않는다: 멈춘 동안 옮긴 손이 한 번에 뛴 것처럼 보인다).
var _replaying := false


func _init() -> void:
	add_to_group(GROUP)
	add_child(pause_log)


func _ready() -> void:
	touch_input.apply(move_data)  # 손가락 → 이동 연결 값 (F2)
	GameSettings.load_settings()
	skill_button_enabled = GameSettings.skill_button_enabled


func _unhandled_input(event: InputEvent) -> void:
	var now := Time.get_ticks_usec() / 1_000_000.0
	var check := touch_input.last_check
	if touch_log:
		touch_log.before(event, self)
	note_frame(_live_frame)  # 진짜 손가락만 진짜 프레임 길이로 잰다 (시각을 직접 넣는 시험·시뮬은 실제 시계와 섞이지 않는다)
	var used := handle_event(event, now)
	note_frame(-INF)
	if touch_log:
		touch_log.note(event, now, "모음" if _is_charging() else ("쥠" if touch_input.is_active() else "-"),
			{} if is_same(check, touch_input.last_check) else touch_input.last_check, skill_caster)
	if used:
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	_live_frame = Time.get_ticks_usec() / 1_000_000.0


## 프레임이 이벤트를 다 꺼낸 뒤 (다음 이벤트까지가 그 프레임 길이). 시험은 직접 부른다.
func note_frame(time: float) -> void:
	_frame_at = time


## 테스트에서 시간을 직접 넣어 호출할 수 있다. 반환: 이벤트를 처리했으면 true.
func handle_event(event: InputEvent, time: float) -> bool:
	var gap := time - _frame_at
	touch_input.frame_gap = gap if gap >= 0.0 and gap <= 0.3 else 0.0  # 더 길면 멈춤(일시정지)이었다
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			return _on_down(touch.index, touch.position, time)
		return _on_up(touch.index, touch.position / touch_unit, time, touch.canceled)
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		return _on_drag(drag.index, drag.position / touch_unit, time)
	return false


func _on_down(index: int, raw: Vector2, time: float) -> bool:
	if not touch_input.is_active():  # 쥔 손가락이 있으면 그 손가락의 단위 그대로
		touch_unit = TouchUnit.of(viewport_size())
	var pos := raw / touch_unit
	if _cancel_wait >= 0.0:  # 새 누름: 기다리던 취소 발동은 지금 낸다 (터치 취소 = 손 떼기; 옛 타이머가 새 누름을 풀지 않게도, Codex 541a9e29)
		if skill_caster and _focused:  # 앱 전환이 낀 취소는 cancel_all이 이미 지웠다 (포커스가 없으면 버린다)
			_cancel_wait = -1.0
			skill_caster.gesture_up(_cancel_index, _cancel_time)
		else:
			drop_pending_release()
	if skill_caster and skill_caster.input.is_down() and skill_caster.input.index == index:
		skill_caster.cancel_input()  # 같은 손가락이 또 눌림 = 그 손 뗌을 놓쳤다 (판이 멈춘 동안 뗌): 옛 모으기를 내지 않고 버린다 (18.2 보고)
	if skill_caster and skill_caster.player and skill_caster.player.hinder.struggle():  # 삼켜짐: 어느 손가락이든 누를 때마다 두드림 한 번 (걷는 손가락 자리만 잡아 둔다)
		if not is_on_skill_button(raw):
			touch_input.touch_down(index, pos, time)
		return true
	# 버튼 위에서 시작한 터치는 (스킬이 받지 않더라도) 이동 손가락이 되지 않는다.
	if is_on_skill_button(raw):
		skill_caster.on_press(index, time)
		return true
	InputSensitivity.apply(touch_input)  # 설정 "내닫기 감도" (판 중에 바꿔도 다음 누름부터)
	if not touch_input.touch_down(index, pos, time):
		return false
	if gestures_enabled and skill_caster:
		skill_caster.gesture_down(index, pos, time)
		tap_target.down(player, raw, touch_unit, time)
	return true


func _on_drag(index: int, pos: Vector2, time: float) -> bool:
	if _is_button_finger(index):
		return true
	if index != touch_input.get_move_index():
		return false
	var held := _aim_only()  # 이 끌기가 모으기를 풀어도(M1 멀리 끌기) 그 끌기 자체는 내닫기가 아니다
	if skill_caster:
		skill_caster.gesture_move(index, pos, time)
	var judge := not held and not _aim_only()  # 손짓으로 모으기가 시작된 뒤엔 손가락이 움직여도(미끄러져도) 떼기 전까지 조준만 (시험판 5 광개토)
	var flick := touch_input.touch_move(index, pos, time, skill_caster != null and skill_caster.is_charging(), judge)  # 모으며 조준 중엔 세게 튕겨야 내닫기
	if flick != Vector2.ZERO and skill_caster and skill_caster.is_charging():
		skill_caster.cancel_input()  # 모으기 취소는 내닫기나 손 떼기로만: 튕기면 모으기를 버리고 내닫는다
	_on_flick(flick, time)
	return true


func _on_up(index: int, pos: Vector2, time: float, canceled: bool) -> bool:
	if _cancel_wait >= 0.0 and index == _cancel_index:  # 기다리는 동안 그 손가락의 소식
		if canceled:
			return true  # 같은 취소가 또 옴: 기다림 그대로 (한 번만 낸다)
		_cancel_wait = -1.0  # 진짜 손 뗌: 지금 한 번만 낸다 (삼키지 않음)
		if skill_caster:
			skill_caster.gesture_up(index, _cancel_time)
		return true
	if _is_button_finger(index):
		if canceled:
			skill_caster.cancel_input()
		else:
			skill_caster.on_release(index, time)
		return true
	if index != touch_input.get_move_index():
		return false
	if canceled:
		var keep := _aim_only() and _focused
		touch_input.reset()
		if skill_caster and keep:  # 가장자리로 미끄러짐 등: 앱 전환이 아니면 잠깐 뒤 손 떼기처럼 낸다
			_cancel_wait = move_data.cancel_release_wait if move_data else 0.15
			_cancel_index = index
			_cancel_time = time
		elif skill_caster:
			skill_caster.gesture_cancel(index)
		return true
	var charging := _is_charging()
	var tap := touch_input.bridged and skill_caster != null and SkillGesture.pending(skill_caster, index)  # 이은 닿음이 톡 자리에 있다: 톡이 이긴다
	var flick := touch_input.touch_up(index, pos, time, not charging and not tap)
	if _replaying:
		flick = Vector2.ZERO
	if not charging:
		if flick != Vector2.ZERO and skill_caster and skill_caster.is_charging():
			skill_caster.cancel_input()  # 버튼으로 모으는 중 이동 손가락 내닫기 = 모으기 취소
		_on_flick(flick, time)  # 대시를 먼저 시작해야 아래에서 대시 연계로 판정된다
	else:
		dash_note = "모으기 놓음 (손 떼기는 늘 발동)"
	if flick == Vector2.ZERO and not charging:
		_note_check()
	var picks := skill_caster != null and flick == Vector2.ZERO and not charging and not _replaying and SkillGesture.pending(skill_caster, index)
	if picks:
		if tap_target.tapped(player, time) and touch_log:
			touch_log.note_pick(pos * touch_unit, time, tap_target.note)
	else:
		tap_target.lifted(pos, time)
	if skill_caster:
		if charging:
			skill_caster.gesture_up(index, time)
		elif gestures_enabled and skill_caster.try_dash_release():
			skill_caster.gesture_cancel(index)  # 대시 중·직후 손 떼기 = 파도격
		elif flick != Vector2.ZERO:
			skill_caster.gesture_cancel(index)
		else:
			skill_caster.gesture_up(index, time)
	return true


func set_skill_button_enabled(enabled: bool) -> void:
	skill_button_enabled = enabled
	GameSettings.skill_button_enabled = enabled
	if is_inside_tree():
		GameSettings.save_settings()


func viewport_size() -> Vector2:
	return get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(720, 1280)


func skill_button_center() -> Vector2:
	return viewport_size() - skill_button_offset


func is_on_skill_button(pos: Vector2) -> bool:
	return skill_button_enabled and skill_caster != null \
		and pos.distance_to(skill_button_center()) <= skill_button_radius * skill_button_hit_scale



func _is_button_finger(index: int) -> bool:
	return skill_caster != null and skill_caster.input.is_from(SkillInput.Source.BUTTON) \
		and skill_caster.input.index == index


## 손짓 모으기 중 튕기면 모으기를 버리고 내닫는지 (TouchMoveData.charge_flick_dashes, 기본 끔 = 떼기 전까지 유지).
func _charge_flick_dashes() -> bool:
	return move_data != null and move_data.charge_flick_dashes


## 손짓으로 모으는 중이라 끌기가 조준일 뿐인지.
func _aim_only() -> bool:
	return _is_charging() and not _charge_flick_dashes()


func _is_charging() -> bool:
	return skill_caster != null and skill_caster.is_gesture_charging()


func _on_flick(dir: Vector2, time: float) -> void:
	if dir == Vector2.ZERO:
		return
	last_flick_dir = dir
	last_flick_time = time
	if player:
		var ok := player.request_dash(dir)
		touch_input.last_check["dash"] = "나감" if ok else "막힘"  # 손가락 기록 (TouchLog)
		if not ok:
			touch_input.undo_flick()  # 나가지 않은 내닫기가 다음 튕김 기준을 낮추지 않게
		dash_note = "대시 %s (%dpx·%d/s)" % ["성공" if ok else "막힘: 충전 없음",
			roundi(float(touch_input.last_check.get("dist", 0))), roundi(float(touch_input.last_check.get("speed", 0)))]


## 마지막 판정 결과를 진단 문구로.
func _note_check() -> void:
	var c := touch_input.last_check
	if c.is_empty() or c.get("result", "") == "플릭":
		return
	dash_note = "대시 아님: %s (%dpx·%d/s, 필요 %d/s, 직전 %d/s)" % [c["result"], roundi(c["dist"]),
		roundi(c["speed"]), roundi(c["need"]), roundi(c["prev"])]


func _physics_process(delta: float) -> void:
	if _cancel_wait >= 0.0:
		_cancel_wait -= delta
		if _cancel_wait < 0.0 and skill_caster:
			skill_caster.gesture_up(_cancel_index, _cancel_time)  # 그 사이 포커스를 잃었으면 cancel_all이 이미 지웠다
	if player:  # 제자리 누름 판정 중엔 걷지 않는다 (밀림 허용 안의 손가락 흔들림으로 미끄러지지 않게, 18.7)
		var hold := skill_caster != null and SkillGesture.pending(skill_caster, touch_input.get_move_index())
		player.set_move_input(Vector2.ZERO if hold else touch_input.get_move_vector())


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_focused = false
		cancel_all()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_focused = true


## 기다리던 취소 발동과 그 모으기를 버린다 (구역 넘기 ZoneHop·광폭 멈춤·고르기 화면). 기다리는 것이 없으면 아무것도 안 한다.
func drop_pending_release() -> void:
	if _cancel_wait < 0.0:
		return
	_cancel_wait = -1.0
	if skill_caster:
		skill_caster.cancel_input()


## 진행 중인 터치를 모두 잊는다 (앱 전환, 레벨업 선택 화면처럼 손가락 떼기를 놓치는 경우).
func cancel_all() -> void:
	_cancel_wait = -1.0  # 기다리던 취소 발동도 버린다
	pause_log.clear()
	touch_input.reset()
	if skill_caster:
		skill_caster.cancel_input(true)  # 화면이 덮는 취소: 흩어짐 없이
	if player:
		player.set_move_input(Vector2.ZERO)


## 광폭 멈춤 직전 (FrenzyFreeze._begin): 멈춘 동안 온 누름·뗌을 적기 시작.
func arm_pause_log() -> void:
	pause_log.arm()


## 광폭 멈춤이 풀림 없이 사라짐 (FrenzyFreeze._exit_tree): 적기만 끈다 (손 입력은 그대로).
func disarm_pause_log() -> void:
	pause_log.clear()


## 광폭 멈춤이 풀림 (FrenzyFreeze.finish). 멈춘 동안의 끌기는 적지 않는다: 풀린 뒤 첫 끌기가 손가락 자리를 새로 잡는다: 멈춘 동안 온 누름·뗌(PauseTouchLog)을 그 시각대로 넣는다.
## 쥐고 있던 손가락(이동·모으기)은 그대로 이어지고, 멈춘 동안 뗀 모으기는 지금 나간다 (사용자 12-13 '모았는데 안 터짐':
## 예전엔 cancel_all로 다 지워 쥔 모으기가 사라졌다). 고르기·설정 화면은 화면을 누르는 동안이라 예전대로 cancel_all.
## 시각은 손이 닿은 실제 시각 그대로: 모으기 세기는 처음부터 실제 시간으로 재고(멈춤·히트스톱 동안도 찬다), 멈춘 동안 이 노드(PAUSABLE)는
## 입력을 받지 않아 같은 누름·뗌이 두 번 들어가지 않는다 (시험 test_frozen_real_release_fires_once).
func resume_after_pause() -> void:
	_replaying = true
	for ev: Array in pause_log.take():
		handle_event(ev[0], ev[1])
	_replaying = false
	if player and not touch_input.is_active():
		player.set_move_input(Vector2.ZERO)
