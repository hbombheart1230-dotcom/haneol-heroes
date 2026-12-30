class_name BotTouchReplay
extends RefCounted
## 봇이 한 손짓(BotLift.tape)을 진짜 TouchController에 화면 터치로 다시 넣어, 같은 행동이 나오나 본다 (12-26 astra 검토의 합격 시험).
## 손가락은 하나: 톡·튕기기·모으기·끌기를 같은 번호로 넣는다. 보는 것 = 내닫기(나감·방향), 톡, 모으는 중인지, 걷는 방향.
## 못 보는 것: 손이 그만큼 빠를 수 있나 (한 틱 안에 떼고 다시 대는 것도 넣는다), 반격·낙법처럼 판의 형편이 정하는 것.

const DRAG := 38.0  ## 걷기 끌기 (px): 걷기 문턱(36)보다 멀고 꺾어 잇는 튕김(40)보다 짧다
const FLICK := 160.0
const HOP := Vector2(150.0, 0.0)  ## 다시 댈 때 옮기는 자리: 앞 손짓에 이어지지 않게 (TouchMoveInput.bridge_radius)
const E := 0.002  ## 한 틱 안 손짓 사이 (초)

var rig: Node  # charge_cancel_rig.gd
var bad: Array = []
var seen := {"dash": 0, "tap": 0, "charge": 0, "walk": 0}
var _down := false
var _at := Vector2(300, 800)
var _dir := Vector2.ZERO
var _t := 0.0
var _flips := 0
var _dashes: Array = []


func _init(p_rig: Node) -> void:
	rig = p_rig
	rig.player.dash_started.connect(func(d: Vector2) -> void: _dashes.append(d))


func run(tape: Array) -> Array:
	var held := false
	for x: Dictionary in tape:
		_tick(x, held)
		held = x["hold"]
	return bad


func _tick(x: Dictionary, held: bool) -> void:
	var t: float = x["t"]
	_t = t - 0.015
	if rig.caster.is_gesture_charging() != bool(x["was"]):
		bad.append("%.2f 모으는 중: 봇 %s, 게임 %s" % [t, x["was"], rig.caster.is_gesture_charging()])
	rig.player.dash.charges = rig.player.dash.max_charges
	var acts: Array = x["acts"]
	var dash := Vector2.INF
	for a: Array in acts:
		dash = a[1] if a[0] == "dash" else dash
	if held and not x["hold"] and dash == Vector2.INF:
		_up()
	if dash != Vector2.INF:
		_flick(dash, held, t)
	for a: Array in acts:
		if a[0] == "tap":
			_tap(t)
	if x["hold"] and not held:
		seen["charge"] += 1
		_press(t)
	elif not x["hold"]:
		_walk(x["move"], t)
	rig.t = t
	rig.tick()
	rig.player._dash_time_left = 0.0


func _flick(dir: Vector2, held: bool, t: float) -> void:
	if not (held and _down):  # 누른 채(모으기 전)면 그 손가락으로, 아니면 떼고 다시 대서 튕긴다
		_press()
	_dashes.clear()
	_drag(_at + dir.normalized() * FLICK)
	_dir = Vector2.INF
	seen["dash"] += 1
	if _dashes.is_empty():
		bad.append("%.2f 내닫기: 봇만 나갔다" % t)
	elif (_dashes[0] as Vector2).dot(dir.normalized()) < 0.99:
		bad.append("%.2f 내닫기: 방향이 다르다" % t)


func _tap(t: float) -> void:
	_press()
	var before: float = rig.caster.gesture.last_tap
	_up(t)
	seen["tap"] += 1
	if rig.caster.gesture.last_tap == before:
		bad.append("%.2f 톡: 봇만 쳤다" % t)


func _walk(move: Vector2, t: float) -> void:
	if move.length() < 0.01:
		_up()
		return
	var d := move.normalized()
	if not _down or _dir == Vector2.INF or _dir.dot(d) < 0.999:
		_press()
		_drag(_at + d * DRAG)
		_dir = d
	seen["walk"] += 1
	if rig.ctrl.touch_input.get_move_vector().normalized().dot(d) < 0.99:
		bad.append("%.2f 걷기: 방향이 다르다" % t)


## at: 게임이 시각을 재는 손짓(모으기 누름, 톡 뗌)은 봇이 적은 그 시각에 (몇 천 분의 일 초 이르면 모으기 문턱의 끝에서 갈린다).
func _press(at := -1.0) -> void:
	_up()
	_flips += 1
	_at = Vector2(300, 800) + (HOP if _flips % 2 == 0 else Vector2.ZERO)
	_send(true, at)
	_down = true
	_dir = Vector2.ZERO


func _up(at := -1.0) -> void:
	if _down:
		_send(false, at)
	_down = false


func _send(pressed: bool, at := -1.0) -> void:
	_t = _t + E if at < 0.0 else at
	rig.t = _t
	rig.touch(_at, pressed)


func _drag(to: Vector2) -> void:
	_t += E
	_at = to
	var e := InputEventScreenDrag.new()
	e.position = to
	rig.ctrl.handle_event(e, _t)
