class_name BotFinger
extends RefCounted
## 봇의 손짓을 그 판의 진짜 TouchController에 화면 터치로 넣는다 (12-26, HH_BOT_FINGER=1, 봇 23은 늘 켬).
## BotTouchReplay는 적은 손짓을 빈 방에서 되풀이하므로 기절·묶임·삼켜짐·구역 넘기·패 고르기·칼 박힘을 모른다. 여기서는 판이 그대로 돌고
## 봇이 부르던 것(내닫기·톡·반격·모으기·걷기)이 모두 손가락 하나를 거친다. 게임이 안 받은 손짓은 판에서도 안 나간다 = 재는 것이면서 고침이다.
## 끄면 봇은 앞과 줄까지 같다. 난수를 안 쓴다. 못 보는 것: 손이 그만큼 빠른가 (한 틱 안에 떼고 다시 대는 것도 넣는다).

const WALK := 38.0  ## 막 댄 손가락을 미는 거리 (px): 걷기 문턱(36) 밖이고, 다시 대서 튕김(45)보다 짧다
const FULL := 52.0  ## 다 민 거리 (여기서 걷기가 제 빠르기). CREEP씩 천천히 민다
const CREEP := 3.0
const SETTLE := 0.11  ## 댄 뒤 이만큼(초)은 더 밀지 않는다 (판정 창 0.1초: 다시 대서 튕김으로 읽히지 않게)
const SLIDE := 10.0  ## 한 틱에 이만큼까지는 쥔 채로 방향을 돌리고, 더 크게 꺾으면 떼고 다시 댄다
const FLICK := 200.0
const E := 0.002
const SPOTS := [Vector2(220, 700), Vector2(480, 700), Vector2(220, 940), Vector2(480, 940)]  ## 걷기·튕기기: 다시 댈 자리 (_clear_spot)
const TAP_AT := Vector2(300, 1050)  ## 톡·모으기는 늘 한자리 (옮겨 찍으면 적을 고른다, TapTarget)
const STATES := ["삼킴", "날아감", "큰밀기", "끌림", "묶임", "칼박힘", "넘기", "필살", "대장", "물결"]

static var ON: bool = BotVersion.ask("HH_BOT_FINGER") == "1"
static var c := {}
## 어긋난 첫 몇 개 [판 시각, 종류, 상태] (줄이 길어지지 않게 MAX_NOTE까지).
static var notes: Array = []
const MAX_NOTE := 14

static var _ctrl: TouchController
static var _bot: BossSim
static var _caster: SkillCaster
static var _t := 0.0
static var _k := 0
static var _down := false
static var _at := Vector2.ZERO
static var _dir := Vector2.ZERO  ## 걷는 손가락이 민 방향 (0 = 톡·모으기, INF = 튕긴 뒤)
static var _far := 0.0
static var _push_at := -INF
static var _rest_at := -INF
static var _casts: Array = []
static var _state := ""
static var _hot := false
static var _owed := false


static func reset() -> void:
	c = {"n": {}, "bad": {}, "in": {}, "st": {}}
	notes = []
	_ctrl = null
	_bot = null
	_down = false
	_t = -INF
	_push_at = -INF
	_rest_at = -INF


## 이 판에 진짜 손 받는 곳이 있나.
static func active() -> bool:
	return ON and is_instance_valid(_ctrl) and _bot != null


## 봇 틱의 맨 앞 (BotLift.begin).
static func begin(bot: BossSim) -> void:
	if not ON:
		return
	if _bot != bot:
		reset()
		_bot = bot
		_caster = bot.caster
		_ctrl = bot.player.get_parent().get_node_or_null("TouchController") as TouchController if bot.player.get_parent() else null
		if _ctrl and not _caster.skill_started.is_connected(_cast):
			_caster.skill_started.connect(_cast)
			bot.player.dash_started.connect(_dashed)
	if not active():
		return
	_t = maxf(_t, bot._t - 0.015)
	_state = state_of(bot)
	_hot = in_danger(bot)
	if _down and not _ctrl.touch_input.is_active():  # 패 고르기·구역 넘기가 손을 다 지웠다 (cancel_all): 다시 대야 한다
		_down = false
		_count("지워짐")
	if bot.charge.holding() and not _held():
		_miss("쥔 모으기 없음")  # 봇은 쥐고 있다고 여기는데 게임에는 누름이 없다
		bot.charge._hold_left = -1.0


static func _cast(slot: SkillCaster.Slot, _d: SkillDef) -> void:
	_casts.append(slot)


## 내닫기가 시작됐다. 튕기지 않았는데 시작했으면 손을 안 거친 샛길이다.
static func _dashed(_d: Vector2) -> void:
	if active() and not _owed:
		_miss("손을 안 거친 내닫기")
	_owed = false


static func state_of(bot: BossSim) -> String:
	var p := bot.player
	if bot.caster.process_mode == Node.PROCESS_MODE_DISABLED:  # ZoneHop._freeze_input
		return "넘기"
	if p.hinder.locked():
		return "삼킴"
	if p.knock.active():
		return "날아감"
	if p.hinder.blast.pushing():
		return "큰밀기"
	if p.cc_guard.pulling():
		return "끌림"
	if p.cc_guard.rooted():
		return "묶임"
	if p.bite.active():
		return "칼박힘"
	if BotAnswer._open:
		return "필살"
	return "대장" if bot.boss != null and is_instance_valid(bot.boss) and not bot.boss.health.is_dead() else "물결"


static func in_danger(bot: BossSim) -> bool:
	var pos := bot.player.global_position
	for e: Enemy in bot.enemies():
		if e.attack and e.attack.state == EnemyAttack.State.WINDUP and e.attack.contains(pos):
			return true
	return false


static func _count(kind: String) -> void:
	c["n"][kind] = int(c["n"].get(kind, 0)) + 1
	var s: Array = (c["st"] as Dictionary).get_or_add(_state, [0, 0])
	s[0] += 1


static func _miss(kind: String, why := "") -> void:
	c["bad"][kind] = int(c["bad"].get(kind, 0)) + 1
	if _hot:
		c["in"][kind] = int(c["in"].get(kind, 0)) + 1
	var s: Array = (c["st"] as Dictionary).get_or_add(_state, [0, 0])
	s[1] += 1
	if notes.size() < MAX_NOTE:
		notes.append([snappedf(_t, 0.01), kind, _state, _hot, why])


# --- 봇이 부르는 손짓 ---

## 튕기기. 반환: 게임이 내닫기를 받았나 (Player.request_dash와 같은 뜻).
static func flick(dir: Vector2) -> bool:
	_count("내닫기")
	if _state == "넘기":
		_miss("내닫기: 넘는 중")
		return false
	var charging := _caster.is_gesture_charging()
	# 막 누른 손가락(모으기 전)이나 연계가 열린 손가락(떼면 기술이 나간다)은 그대로 튕기고, 아니면 떼고 다시 대서.
	if not (_down and (_held() or (_linked() and _t - _ctrl.last_flick_time > 0.13))):
		_press(-1.0, Vector2.INF, "튕기려고")
	var was := _ctrl.last_flick_time
	_ctrl.touch_input.last_check = {}
	_owed = true
	var from: Vector2 = TouchTrail.point_at(_ctrl.touch_input._samples, _t + E - _ctrl.touch_input.flick_window)[1]  # 게임이 재는 시작 자리: 걷던 손가락이면 0.1초 앞
	_drag(from + dir.normalized() * FLICK)
	if _ctrl.last_flick_time == was:
		_owed = false
		_dir = Vector2.INF
		_miss("내닫기: 모으는 중" if charging else "내닫기: 안 읽힘", "%s 누름 %d" % [_ctrl.touch_input.last_check.get("result", ""), _caster.input.state])
		return false
	if _ctrl.last_flick_dir.dot(dir.normalized()) < 0.99:
		_miss("내닫기: 방향", "%.0f도" % rad_to_deg(_ctrl.last_flick_dir.angle_to(dir)))
	var ok := String(_ctrl.touch_input.last_check.get("dash", "")) == "나감"
	_dir = Vector2.INF if ok else dir.normalized()  # 칸이 없어 안 나갔으면 앵커가 제자리로 돌아간다 (undo_flick): 그쪽으로 다 민 걷기다
	_far = FULL
	return ok


## 톡. want = 봇이 바란 기술 (NONE = 평타·마무리는 게임이 정함). 반환: 나간 기술.
static func tap(want: SkillCaster.Slot = SkillCaster.Slot.NONE) -> SkillCaster.Slot:
	_count("반격" if want == SkillCaster.Slot.COUNTER else "톡")
	if _state == "넘기":
		_miss("톡: 넘는 중")
		return SkillCaster.Slot.NONE
	var struck := _bot.player.hinder.struggles
	var last := _caster.gesture.last_tap
	_casts = []
	if _down and (_held() or _linked()):  # 막 누른 손가락·연계가 열린 손가락은 떼는 것이 곧 톡이다
		_lift(_bot._t)
	else:
		_press(_bot._t, TAP_AT)
		_casts = []
		_lift(_bot._t + E)
	if want != SkillCaster.Slot.NONE:
		if not want in _casts and _state != "날아감":  # 날아가는 동안은 어느 길로도 기술이 없다 (SkillFlow.cast_def)
			_miss("반격: 안 나감")
	elif _casts.is_empty() and _caster.gesture.last_tap == last and _bot.player.hinder.struggles == struck:
		_miss("톡: 안 읽힘")
	return _casts[0] if not _casts.is_empty() else SkillCaster.Slot.NONE


## 모으기 누름 (SimCharge). 게임이 안 받으면 false.
static func hold() -> bool:
	_count("모으기")
	if _state == "넘기":
		_miss("모으기: 넘는 중")
		return false
	_press(_bot._t, TAP_AT, "모으려고")
	if _held():
		return true
	_miss("모으기: 안 받음")
	_up()
	return false


static func let_go() -> void:
	_lift(_bot._t)


## 모으던 것을 기술 없이 그만둔다 (판 끝·내닫기 뒤). 이미 튕겼으면 게임도 그 누름을 지웠다: 손가락은 그대로 둔다.
static func drop() -> void:
	if _down and _held():
		BotSwap.real(_ctrl.cancel_all)
		_down = false


## 구역 넘기로 가는 길 (game_autopilot, BotDecision을 안 거치는 갈래). dash면 내닫고 아니면 걷는다. 반환: 내달았나. 끄면 앞 봇과 같다.
static func hop(bot: BossSim, dir: Vector2, dash: bool) -> bool:
	if not ON:
		if dash:
			return bot.player.request_dash(dir)
		bot.player.set_move_input(dir)
		return false
	BotLift.begin(bot)
	var ok := false
	if bot.charge.holding() and not BotLift.wait():
		bot.charge.stop(bot)
	if dash:
		ok = BotLift.dash(bot.player, dir)
		if ok:
			bot.player.set_move_input(Vector2.ZERO)
	else:
		bot.player.set_move_input(dir)
	BotLift.finish(bot, EnemyAttack.now_sec())
	return ok


## 봇 틱의 맨 뒤: 봇이 정한 걷기를 손가락으로 (모으기를 쥔 동안은 그 손가락이다).
static func finish(want: Vector2, away: bool) -> void:
	if not active():
		return
	if _state == "넘기" or _bot.charge.holding():
		_bot.player.set_move_input(Vector2.ZERO)
		return
	if away or want.length() < 0.01:
		if away or not _linked():  # 연계가 열린 채 떼면 기술이 나간다: 서려면 손가락을 가운데로 모은다
			_up("쉼")
		elif _dir != Vector2.INF and _slide(_ctrl.touch_input.get_anchor()):
			_dir = Vector2.INF
			_rest_at = _t
		_bot.player.set_move_input(Vector2.ZERO)
		return
	var d := want.normalized()
	var flicked := _ctrl.last_flick_time
	var why := "댄 지 %.2f 튕긴 지 %.2f" % [_t - _push_at, _t - flicked]
	var there := _push(d)
	there = there or _ctrl.last_flick_time != flicked
	var got := Vector2.ZERO if _held() else _ctrl.touch_input.get_move_vector()
	_bot.player.set_move_input(got)
	if there:  # 돌리는 중은 어긋남이 아니다
		_count("걷기")
		if _ctrl.last_flick_time != flicked:  # 걷던 손가락이 튕김으로 읽혀 봇이 바라지 않은 내닫기가 나갔다
			_miss("걷기가 튕김으로 읽힘", why)
			_dir = Vector2.INF
			return
		if got.length() < 0.01 or got.normalized().dot(d) < 0.97:
			_miss("걷기: 방향", "%.2f %.0f도" % [got.length(), rad_to_deg(got.angle_to(d))])


## 걷는 손가락을 d쪽으로. 반환: 이 틱에 그 자리에 닿았나.
static func _push(d: Vector2) -> bool:
	var a := _ctrl.touch_input.get_anchor()
	if _down and _dir == Vector2.INF:  # 튕긴 뒤: 앵커가 손가락 자리로 옮겨 왔다
		_set_walk(d)
		if _t - _rest_at <= SETTLE:  # 방금 가운데로 모은 손가락: 확 밀면 튕김이다
			return _slide(a + d * WALK)
		_drag(a + d * WALK)
		return true
	if _down and _dir != Vector2.ZERO:
		if _t - _push_at > SETTLE:
			_far = minf(_far + CREEP, FULL)
		var to := a + d * _far
		if _linked() or to.distance_to(_at) <= _step():
			_dir = d
			return _slide(to)
	_press()
	_set_walk(d)
	_drag(_at + d * WALK)
	return true


static func _set_walk(d: Vector2) -> void:
	_far = WALK
	_dir = d
	_push_at = _t


## 한 틱에 옮길 수 있는 만큼만: 막 민 뒤(그 거리가 아직 판정 창 안)는 거의 그대로, 튕긴 뒤 0.8초(다시 대서 튕김이 쉬울 때)는 반만.
static func _step() -> float:
	if _t - _push_at <= SETTLE:
		return 1.0
	return SLIDE * 0.5 if _t - _ctrl.last_flick_time < 0.85 else SLIDE


static func _slide(to: Vector2) -> bool:
	if to.distance_to(_at) > 0.01:
		_drag(_at.move_toward(to, _step()))
	return to.distance_to(_at) < 0.5


# --- 손가락 ---

static func _held() -> bool:
	return _caster.input.is_from(SkillInput.Source.GESTURE) and _caster.input.state in [SkillInput.State.PRESSED, SkillInput.State.CHARGING]


## 지금 떼면 나갈 내닫기 연계 (파도격·반격)가 있나.
static func _linked() -> bool:
	return SkillGesture.link_slot(_caster) != SkillCaster.Slot.NONE


static func _press(at := -1.0, spot := Vector2.INF, why := "다시 댐") -> void:
	_up(why)
	_at = spot if spot != Vector2.INF else _clear_spot()
	_send(true, at)
	_down = true
	_dir = Vector2.ZERO


## 톡·모으기가 아니라 자리를 옮기려고 떼기: 연계가 열려 있으면 게임은 그것만으로 기술을 낸다. 봇이 바라지 않은 것은 셈한다.
static func _up(why := "") -> void:
	if not _down:
		return
	var keep := _casts
	_casts = []
	_lift()
	if not _casts.is_empty():
		_miss("떼기만 했는데 기술", why)
	_casts = keep


## 게임은 뗀 자리에서 가던 쪽으로 바로 다시 누르면 한 손짓으로 잇는다 (TouchMoveInput._bridge: 뗀 빠르기로 앞을 넓게 본다).
## 그 줄에서 가장 먼 자리를 고른다: 두 자리만 번갈아 쓰던 때는 걷기가 튕김으로 읽혔다 (어려움 12판에 171번, 12-26).
static func _clear_spot() -> Vector2:
	var l: Dictionary = _ctrl.touch_input._lift
	if l.is_empty():
		return SPOTS[0]
	var ahead: Vector2 = (l["pos"] as Vector2) + (l["vel"] as Vector2) * _ctrl.touch_input.bridge_time * 1.5
	var best: Vector2 = SPOTS[0]
	var far := -1.0
	for q: Vector2 in SPOTS:
		var d := q.distance_to(Geometry2D.get_closest_point_to_segment(q, l["pos"], ahead))
		if d > far:
			far = d
			best = q
	return best


static func _lift(at := -1.0) -> void:
	if _down:
		_send(false, at)
	_down = false


## 자리는 손가락 단위로 적고 화면 px로 바꿔 넣는다 (TouchUnit).
static func _send(pressed: bool, at: float) -> void:
	_t = maxf(_t + E, at)
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = _at * (TouchUnit.of(_ctrl.viewport_size()) if pressed else _ctrl.touch_unit)
	e.pressed = pressed
	BotSwap.real(_ctrl.handle_event.bind(e, _t))


static func _drag(to: Vector2) -> void:
	_t += E
	_at = to
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = to * _ctrl.touch_unit
	BotSwap.real(_ctrl.handle_event.bind(e, _t))


## [bot] 줄 finger.
static func report() -> Dictionary:
	var d := c.duplicate(true)
	d["notes"] = notes
	return d
