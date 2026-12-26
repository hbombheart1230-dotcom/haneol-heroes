class_name BotTapSense
extends RefCounted
## 봇 24b (12-26, HH_BOT_TAPSENSE=1, player_panel.md 34절): 봇이 제 손의 느림을 알고 고른다. 걷는 중에 톡을 치면 BotPace.cycle() 동안 못 걷고 못 튕긴다.
## 그 사이에 위험이 닿을 것 같으면 안 치고 계속 걷고, 아니면 친다. 묻는 것은 이것 하나다.
## 새 문턱은 없다: 시간은 손 값(BotPace.cycle)과 이 손의 내닫는 때(BotThumb.dash_line), 위험은 이미 있는 판단(BotEyes.believes_hit · BotArrow.path)과 닿는 거리.
## 아는 것은 화면에서 본 것뿐이다: 알아챈 예고(놓친 것·늦게 본 것은 그대로 모른다), 알아챈 화살, 보이는 적의 자리와 그 움직임. 난수를 안 쓴다.

static var ON: bool = BotVersion.ask("HH_BOT_TAPSENSE") == "1"
## ask 걷는 중에 치려던 틱, tell·arrow·touch 그때 걷기를 고른 까닭.
static var c := {"ask": 0, "tell": 0, "arrow": 0, "touch": 0}
static var _was := {}  # 적 번호 → [자리, 때]: 앞 틱에 본 것
static var _closing := {}  # 적 번호 → 다가오는 빠르기 (px/초)


## 이 사람은 제 손을 아나: 스위치를 켰거나, 봇 25의 아는 사람.
static func on() -> bool:
	return ON or (BotPeople.ON and BotPeople.has(BotPeople.me(), BotPeople.KNOWS))


static func reset() -> void:
	c = {"ask": 0, "tell": 0, "arrow": 0, "touch": 0}
	_was = {}
	_closing = {}


## 매 틱: 보이는 적이 얼마나 빨리 다가오나를 눈에 담는다. 안 보인 틱이 있으면 처음부터 다시 본다.
static func watch(bot: StageSim, list: Array, now: float) -> void:
	if not on():
		return
	var me := bot.player.global_position
	var next := {}
	_closing = {}
	for e: Enemy in list:
		if not SimHuman.visible(bot, e):
			continue
		var id := e.get_instance_id()
		var at := BotSight.at(e)
		next[id] = [at, now]
		if _was.has(id) and now > float(_was[id][1]):
			_closing[id] = closing(_was[id][0], at, me, now - float(_was[id][1]))
	_was = next


## 순수: 나에게 다가오는 빠르기 (내 걸음은 뺀다: 치면 나는 선다).
static func closing(from: Vector2, to: Vector2, me: Vector2, dt: float) -> float:
	return (from.distance_to(me) - to.distance_to(me)) / dt


## 순수: 이만큼 떨어져 이 빠르기로 오는 적이 t초 안에 몸에 닿나 (이미 닿아 있으면 참).
static func touches(dist: float, speed: float, t: float, reach: float) -> bool:
	return dist - maxf(speed, 0.0) * t <= reach


## 순수: 지금 치면 이 예고에 제때 튕길 수 없게 되나. left = 느낀 남은 시간, line = 이 손이 튕기는 때.
static func too_late(left: float, line: float) -> bool:
	return left - BotPace.cycle() < line


## 걷던 손가락으로 치려 한다: true면 치지 않고 걷는다.
static func walk_first(bot: StageSim, list: Array, seen: Array, arrows: Array, now: float) -> bool:
	if not on() or bot.player.move_input == Vector2.ZERO:
		return false
	c["ask"] += 1
	var why := _why(bot, list, seen, arrows, now)
	if why == "":
		return false
	c[why] += 1
	return true


static func _why(bot: StageSim, list: Array, seen: Array, arrows: Array, now: float) -> String:
	var me := bot.player.global_position
	BotSight.put(seen, now)  # 본 값으로 (BotDecision._dodge와 같게)
	var tell := seen.any(func(inf: Dictionary) -> bool:
		return (inf["a"] as EnemyAttack).state == EnemyAttack.State.WINDUP and too_late(BotSight.felt_left(inf, now), BotThumb.dash_line(inf)) and BotEyes.believes_hit(inf, me, now))
	BotSight.back()
	if tell:
		return "tell"
	for a: EnemyArrow in arrows:
		var w := BotArrow.path(a.global_position, a.direction, a.speed, me, BotArrow._wide(a))  # 참자리: 알아챈 화살만 (화면에 보인다)
		if bool(w[0]) and float(w[1]) <= BotPace.cycle():
			return "arrow"
	for e: Enemy in list:
		if _closing.has(e.get_instance_id()) and e.contact_damage > 0 and not (e.data and e.data.contact_only_attacking) \
				and touches(BotSight.at(e).distance_to(me), _closing[e.get_instance_id()], BotPace.cycle(), BossSim.SENSOR + SimWorld.body_r(e)):
			return "touch"
	return ""
