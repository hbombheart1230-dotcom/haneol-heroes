class_name BotLift
extends RefCounted
## 봇 23 '손 바로잡기' (12-26, astra 검토 1·5·7번, player_panel.md 32절): 봇의 손가락을 게임의 손가락 규칙 안에 둔다. 난수를 안 쓴다.
##  HH_BOT_LIFT=1  모으는 중 내닫기: 게임은 손짓으로 모으는 동안 튕겨도 안 내닫는다 (TouchController._aim_only, charge_flick_dashes = false).
##                 봇은 Player.request_dash를 곧장 불러 내달았다. 켜면 먼저 손을 떼고 (모은 만큼 나간다: 게임 그대로) GAP 뒤에야 다시 튕긴다.
##                 모으기를 뗀 뒤 GAP 동안은 손가락이 떠 있다: 걷기·톡도 없다. 급하지 않은 내닫기(붙으러 가기)로 모으기를 깨지는 않는다.
##  HH_BOT_TAP=1   톡을 게임처럼 적는다 (SkillGesture.last_tap): 톡 뒤 0.6초 안에 누르면 모으기가 늦게 시작한다 (gesture_mash_*).
##  HH_BOT_REDASH=1 못 나간 내닫기를 그 예고 내내 포기하지 않는다: 칸이 차면 GAP 간격으로 다시 튕긴다.
## 끄면 셈만 한다 ([bot] 줄 lift): 판은 앞 봇과 줄까지 같다.

## 손을 떼고 다시 대기까지 (초). BotThumb.RETRY와 같은 값 [짐작: 잰 사람 값이 아니다]. HH_BOT_GAP으로 바꿔 결론이 이 값에 매달리는지 본다.
static var GAP: float = float(OS.get_environment("HH_BOT_GAP")) if OS.get_environment("HH_BOT_GAP") != "" else 0.15

static var ON: bool = BotVersion.ask("HH_BOT_LIFT") == "1"
static var TAP: bool = BotVersion.ask("HH_BOT_TAP") == "1"
static var REDASH: bool = BotVersion.ask("HH_BOT_REDASH") == "1"

## all 모으는 중 내달은 수 (켜면 0이어야 한다), in 그 가운데 맞을 예고 안에 서 있던 것, tight 그 예고가 GAP + 한 틱 안쪽에 남았던 것 (손을 뗐다 대면 늦었을 것),
## pressed 모으기가 시작되기 전 누른 채 내달은 것 (게임에서도 된다), lift 내닫으려고 모으기를 뗀 수, redash 다시 튕겨 본 수, walk_tap 걷는 틱에 친 톡 (한 손가락이면 떼었다 다시 밀어야 한다),
## still 걷고 싶었는데 손가락이 떠 있어 선 틱.
## 걷다 친 톡 뒤 BotPace.cycle() 동안 (멈추지 않는 봇도 같은 창으로 센다): tap_n 그 창의 틱 (n = 모든 틱), tap_still 그 가운데 걷고 싶었는데 선 틱, tap_hits 그 창에서 맞은 수 (hits = 모든 맞음).
static var c := {}
## 시험용 기록 (null이면 안 적음): 틱마다 [시각, 걷기, [손짓…]] — 진짜 TouchController로 되풀이한다 (test_bot_touch_replay).
static var tape: Variant = null

static var _bot: BossSim
static var _was := false
static var _until := -INF
static var _flicked := -INF
static var _acts: Array = []
static var _tap_end := -INF


static func reset() -> void:
	c = {"all": 0, "in": 0, "tight": 0, "pressed": 0, "lift": 0, "redash": 0, "walk_tap": 0, "still": 0, "n": 0, "tap_n": 0, "tap_still": 0, "hits": 0, "tap_hits": 0}
	_bot = null
	_was = false
	_until = -INF
	_flicked = -INF
	_tap_end = -INF
	_acts = []
	BotLiftCount.reset()
	BotFinger.reset()


## 봇 틱의 맨 앞.
static func begin(bot: BossSim) -> void:
	if _bot != bot:
		reset()
		_bot = bot
	BotFinger.begin(bot)
	_was = bot.caster.is_gesture_charging()
	_acts = []


## 모으기를 정한 바로 뒤: 이 틱에 뗐으면 손가락이 뜬다 (그 틱의 톡도 없다).
static func let_go(bot: BossSim, now: float) -> void:
	if ON and _was and not bot.charge.holding() and not away(now):
		_until = now + GAP


## 봇 틱의 맨 뒤: 떠 있는 동안은 걷지 않는다.
static func finish(bot: BossSim, now: float) -> void:
	let_go(bot, now)
	c["n"] += 1
	c["tap_n"] += 1 if now < _tap_end else 0
	var wants := bot.player.move_input != Vector2.ZERO
	var walks := wants and not away(now) and not bot.player.is_dashing()
	BotLiftCount.tick(walks, wants and tap_pause(now))
	BotTapAir.tick(walks)
	if away(now):
		c["still"] += 1 if wants else 0
		c["tap_still"] += 1 if wants and now < _tap_end else 0
		bot.player.set_move_input(Vector2.ZERO)
	BotFinger.finish(bot.player.move_input, away(now))
	if tape != null:
		(tape as Array).append({"t": bot._t, "move": bot.player.move_input, "acts": _acts, "hold": bot.charge.holding(), "was": _was})


static func away(now: float) -> bool:
	return ON and now < _until


## 톡 때문에 뜬 손인가.
static func tap_pause(now: float) -> bool:
	return away(now) and _until <= _tap_end


## 두드려도 되나. 봇 25: 톡 때문에 뜬 손은 서서 이어 두드릴 수 있다 (멈춤이 톡 사이보다 긴 사람의 두드림이 재지도 않은 값으로 느려지지 않게).
static func may_combo(now: float) -> bool:
	return not away(now) or (BotPeople.ON and tap_pause(now))


## 모으는 중인가 (급하지 않은 내닫기는 이때 시작하지 않는다).
static func charging() -> bool:
	return ON and _bot != null and _bot.caster.is_gesture_charging()


## 내닫고 싶은데 손가락이 모으기에 쓰이고 있으면 뗀다. true = 이 틱은 못 튕긴다 (방금 뗐거나 아직 떠 있다).
static func wait(flick := true) -> bool:
	if not ON or _bot == null:
		return false
	var now := EnemyAttack.now_sec()
	var free := flick and tap_pause(now) and BotPace.flick_free(_tap_end, now)  # 톡은 손을 뗀 때 셌다: 다시 대기만 하면 튕긴다 (걷기는 멈춤 그대로)
	if flick and tap_pause(now) and not free:
		BotLiftCount.blocked(now)
	if _bot.caster.is_gesture_charging():
		_bot.charge.release(_bot)
		_until = now + GAP
		c["lift"] += 1
		return true
	return away(now) and not free


## 손가락이 톡(반격·두드림)을 칠 수 있나. 모으던 중이면 먼저 떼고 (모은 만큼 나간다) GAP 뒤에. 막 누른 손가락이면 그 손을 떼는 것이 곧 톡이다.
static func may_tap() -> bool:
	if wait(false):
		return false
	if ON and _bot != null and _bot.charge.holding():
		_bot.charge.stop(_bot)
	return true


## 방금 튕겼나: 한 번 튕긴 손가락은 떼고 다시 대야 또 튕긴다 (칼이 박혀 내닫기가 미뤄진 틈에 다음 틱에 또 튕기던 것을 되풀이 시험이 찾음).
## 게임도 같은 손가락의 튕김 사이를 0.12초 막는다 (TouchMoveInput.flick_cooldown).
static func _just_flicked() -> bool:
	return ON and EnemyAttack.now_sec() < _flicked + BotPace.flick_gap(GAP)


## 봇의 모든 내닫기는 여기로 (Player.request_dash 대신).
static func dash(p: Player, dir: Vector2) -> bool:
	if _bot != null and p == _bot.player and (wait() or _just_flicked()):
		return false
	var ok: bool = BotFinger.flick(dir) if BotFinger.active() and p == _bot.player else BotSwap.real(p.request_dash.bind(dir))  # 꺼짐: 예전처럼 곧장
	if ok or BotPace.FLICK:  # 봇 24: 안 나간 튕김도 튕긴 손이다
		_flicked = EnemyAttack.now_sec()
	if ok:
		note("dash", dir)
		if ON and _bot != null and p == _bot.player and _bot.charge.holding():
			_bot.charge.stop(_bot)  # 누르던 손가락으로 튕겼으니 모으기는 없다 (칼이 박혀 내닫기가 미뤄질 때 봇은 계속 모았다: 되풀이 시험이 찾음)
	return ok


static func note(what: String, arg: Variant = null) -> void:
	if tape != null:
		_acts.append([what, arg])


## 톡 하나를 게임처럼 적는다. 시각은 bot._t (SimCharge가 gesture_down에 넣는 것과 같은 시계).
static func tapped(caster: SkillCaster) -> void:
	note("tap")
	BotLiftCount.tap(EnemyAttack.now_sec())
	if caster.player.move_input != Vector2.ZERO:
		c["walk_tap"] += 1
		_tap_end = EnemyAttack.now_sec() + BotPace.cycle()
		if ON and BotPace.WALK_TAP and _bot != null and caster == _bot.caster:
			_until = maxf(_until, EnemyAttack.now_sec() + BotPace.cycle())  # 봇 24: 걷던 손가락을 떼어 쳤다
	if TAP and _bot != null and caster == _bot.caster:
		caster.gesture.last_tap = _bot._t


## 맞은 순간 (BotMetrics).
static func on_hurt() -> void:
	if c.is_empty():
		return
	c["hits"] += 1
	c["tap_hits"] += 1 if EnemyAttack.now_sec() < _tap_end else 0


## 이 예고에 못 나간 내닫기를 다시 튕겨도 되나 (칸이 찼고 앞 시도에서 GAP이 지났다).
static func again(inf: Dictionary, p: Player, now: float) -> bool:
	if not REDASH or not p.dash.can_consume():
		return false
	if _just_flicked() if BotPace.FLICK else now < float(inf.get("nd_at", -INF)) + GAP:  # 봇 24: 진짜 튕긴 때부터 센다 (막힌 부름까지 세면 간격이 두 겹이 된다)
		return false
	c["redash"] += 1
	return true


## 내닫기가 시작된 그 순간 (Player.dash_started: 봇이 모으기를 거두기 전). live = 예고 중인 공격 → [이름, 적].
static func on_dash(caster: SkillCaster, live: Dictionary, pos: Vector2) -> void:
	if not caster.is_gesture_charging():
		c["pressed"] += 1 if caster.input.is_down() else 0
		return
	c["all"] += 1
	var left := INF
	for a: EnemyAttack in live.keys():
		if a.state == EnemyAttack.State.WINDUP and a.contains(pos):
			left = minf(left, a.windup_left())
	c["in"] += 1 if left < INF else 0
	c["tight"] += 1 if left < GAP + 1.0 / 60.0 else 0


## [bot] 줄: 셈 + 모으기를 시작한 수.
static func report(bot: BossSim) -> Dictionary:
	var d := c.duplicate()
	d["hand"] = BotLiftCount.report()
	d["casts"] = bot.charge.casts if bot else 0
	if BotPace.FLICK:
		d["gap"] = snappedf(BotPace.flick_gap(GAP), 0.001)  # 이 사람의 튕김 사이
	if BotPeople.ON:
		d["people"] = BotPeople.report()
	return d
