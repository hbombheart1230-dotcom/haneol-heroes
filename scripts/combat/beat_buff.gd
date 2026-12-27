class_name BeatBuff
extends RefCounted
## ② 늘 켜진 걸음 ×1.3 대신 박자 (EnemyAura가 ally_speed_mult가 있는 버퍼마다 매 틱 부른다):
## 몸짓 0.5초 → 받는 졸병이 함께 몸을 낮춤 → 1.5초 ×1.5로 몰려옴 → 쉼. 몸짓 중에 버퍼를 치면 끊긴다.
## 줄에서 기다리던 무리는 차례를 앞당겨 들어온다 (BeatCall): 북을 두 번 치고, 첫 번에 몸을 낮추고 둘째 번에 들어온다. 부를 무리가 없으면 치지 않는다
## (TroopMoraleData.only_calls, 꽂힌 군기는 예전대로 들어온 졸병의 걸음만 빠르게). 부르는 동안 북잡이를 치면 불린 무리가 주저앉는다.
## 화면에 박자형 힘은 한 번에 하나 (몸짓·몰려옴 중인 버퍼가 있으면 다른 버퍼는 기다림). 받는 졸병은 몸짓 시작에 한 번만 모은다.

enum Phase { REST, CUE, RUSH }
const META := &"beat_state"  ## [단계, 끝 시각, 받는 졸병들, 몸짓 시작 체력, 부르는 북을 어디까지 쳤나 (0~2), 부른 무리들]
const CALLED := &"beat_called"  ## 이번 북이 부른 졸병들 (몸짓부터 몰려옴 끝까지)
const CALL_FROM := &"beat_call_from"  ## 이 북이 다시 무리를 부를 수 있는 때
static var _owner: WeakRef = null


## 이 버퍼가 지금 박자형 힘을 쥐고 있는지 (몸짓·몰려옴 중).
static func busy(e: Enemy) -> bool:
	var s: Array = e.get_meta(META, [])
	return not s.is_empty() and int(s[0]) != Phase.REST


static func _other_busy(e: Enemy, now: float) -> bool:
	var o: Enemy = _owner.get_ref() as Enemy if _owner else null
	if o == null or o == e or not is_instance_valid(o) or o.health.is_dead() or not busy(o):
		return false
	var s: Array = o.get_meta(META)
	var d := TroopFlinch.data()
	var left := float(s[1]) - now
	return left >= -0.1 and left <= maxf(d.cue_time, d.call_time) + d.rush_time + 0.1  # 끝난 기록이나 시계가 되감긴 묵은 기록은 아님


static func tick(e: Enemy, a: EnemyAuraData) -> void:
	var d := TroopFlinch.data()
	var now := EnemyAttack.now_sec()
	var s: Array = e.get_meta(META, [])
	if s.is_empty():
		s = [Phase.REST, now + d.first_delay + float(posmod(e._seed_id(), 7)) / 7.0 * d.first_spread, [], 0, false, []]
		e.set_meta(META, s)
	match int(s[0]):
		Phase.REST:
			# 부를 무리가 곧 준비되면 call_wait초까지 기다렸다 친다 (울려도 아무 일이 없는 북이 되지 않게). 준비될 무리가 없으면 바로 친다
			var waited := now - float(s[1])
			if waited >= 0.0 and not e.is_stunned():
				BufferMark.mend(e)  # 쉼이 끝나면 끊겨 부서졌던 표시가 돌아온다 (부를 무리를 기다리는 동안에도)
			if waited >= 0.0 and _can_begin(e, now) and not _pair_first(e, waited, d) and (waited >= d.call_wait or not BeatCall.waits_for(e, now, d.call_wait - waited, d)):
				_begin_cue(e, a, s, now, d)
		Phase.CUE:
			if _broken(e, int(s[3])) or now > float(s[1]) + 0.3:  # 얼어 있다 늦게 깨어난 몸짓도 끊긴 것
				_to_rest(e, s, now, d, true)
			else:
				if not (s[5] as Array).is_empty():
					_roll(e, s, now, d)
				if now >= float(s[1]):
					_begin_rush(e, s, now, d)
		Phase.RUSH:
			if e.has_meta(CALLED) and _broken(e, int(s[3])):  # 끝난 때보다 먼저 본다: 맞아 멈춘 사이 몰려옴이 끝나도 끊긴 것
				_to_rest(e, s, now, d, true)
			elif now >= float(s[1]):
				_to_rest(e, s, now, d)


## 부르는 북 두 번: 북채가 내려오는 때 (pose_lead)에 첫 번 → 무리가 몸을 낮춤 → 다시 치켜듦. 둘째 번은 몰려오는 순간 (_begin_rush).
static func _roll(e: Enemy, s: Array, now: float, d: TroopMoraleData) -> void:
	var lead := TroopLink.data().pose_lead
	if int(s[4]) == 0 and now >= float(s[1]) - d.call_time + lead:
		s[4] = 1
		TroopLink.strike(e, 0)
		_crouch(s[2])
		_stay_low(e, float(s[1]) - now)
	elif int(s[4]) == 1 and now >= float(s[1]) - lead:
		s[4] = 2
		if e.has_meta(CALLED):
			_lift(e)
		_crouch(s[2])  # 한 번 더 눌러 내려앉은 채 버팀


## 불린 무리는 첫 번 북부터 들어올 때까지 몸을 낮춘 채 버틴다 (뛰어들기 앞의 몸짓과 같은 것, 그림만).
static func _stay_low(e: Enemy, secs: float) -> void:
	var from := FightSense.now()
	for o: Variant in e.get_meta(CALLED, []):
		if is_instance_valid(o):
			(o as Enemy).set_meta(CommanderMoves.TELL_FROM, from)
			(o as Enemy).set_meta(CommanderMoves.TELL_UNTIL, from + secs)


static func _lift(e: Enemy) -> void:
	TroopLink.pose(e)  # 북 치는 몸짓 (북 멘 적만), 나머지는 움찔로 몸짓
	if e.reaction:
		e.reaction.jolt(Vector2.UP)


## 협공이 먼저: 적장 둘이 협공하는 동안은 불러들여도 못 치니, pair_wait초까지 끝나기를 기다린다.
static func _pair_first(e: Enemy, waited: float, d: TroopMoraleData) -> bool:
	var pairs := FoePairs.of(e.get_parent())
	return pairs != null and pairs.live() and waited < d.pair_wait


static func _can_begin(e: Enemy, now: float) -> bool:
	return not (e.is_stunned() or e.is_frozen() or (e.reaction and e.reaction.is_staggered()) or _other_busy(e, now))


## 몸짓 중에 맞았거나 묶였으면 끊김.
static func _broken(e: Enemy, hp0: int) -> bool:
	return e.is_stunned() or e.is_frozen() or e.health.current < hp0 or (e.reaction != null and e.reaction.is_staggered())


static func _begin_cue(e: Enemy, a: EnemyAuraData, s: Array, now: float, d: TroopMoraleData) -> void:
	var near: Array = []
	var heard: Array = []  # 북소리는 몸짓이 닿는 둘레보다 멀리 들린다
	var r2 := a.radius * a.radius
	var h2 := maxf(r2, d.call_radius * d.call_radius)
	for n in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := n as Enemy
		if o != null and o != e and not o.health.is_dead() and o.data != null and not o.data.is_boss:
			var far := o.global_position.distance_squared_to(e.global_position)
			if far <= h2:
				heard.append(o)
			if far <= r2:
				near.append(o)
	var drums := BufferMark.of(e) != null  # 꽂힌 군기는 32 그대로: 짧은 몸짓 한 번, 끊어도 안 주저앉음
	var rested := not drums or now >= float(e.get_meta(CALL_FROM, -INF))  # 보통은 부른 뒤 한참 쉰다 (call_rest)
	var called := BeatCall.pick(heard, now, d) if rested and BeatCall.seen(e, d) else []
	if d.only_calls and called.is_empty() and drums:
		s[1] = now + d.look_gap  # 부를 무리가 생길 때까지 조용히 살핀다
		return
	s[0] = Phase.CUE
	s[1] = now + (d.call_time if drums and not called.is_empty() else d.cue_time)
	near = heard.filter(func(o: Enemy) -> bool: return called.has(GruntSquads.squad_of(o.brain.id)) if BeatCall.waits(o) else near.has(o))
	s[2] = near
	s[3] = e.health.current
	s[4] = 0
	s[5] = called
	_owner = weakref(e)
	_lift(e)
	if called.is_empty():
		return
	if not drums:
		s[4] = 1
		_crouch(near)
		return
	e.set_meta(CALLED, near.filter(func(o: Enemy) -> bool: return BeatCall.waits(o)))
	for q: GruntSquads.Squad in called:
		q.tell_at = maxf(q.tell_at, float(s[1]))
		q.coming_at = float(s[1]) + 0.3  # 둘째 번 북에 들어온다: 그때까지 자리를 비워 둔다 (끊기면 바로 푼다)


## 부른 무리에게 비워 둔 자리를 푼다 (들어올 때, 끊겼을 때).
static func _release(s: Array) -> void:
	for q: GruntSquads.Squad in s[5]:
		q.coming_at = -INF


## 부른 북은 난이도별로 한참 쉰다 (call_rest): 무리가 들어왔거나 끊겼을 때만. 아무도 못 들어왔으면 다음 쉼 뒤에 다시 부른다.
static func _spent(e: Enemy, now: float, d: TroopMoraleData) -> void:
	e.set_meta(CALL_FROM, now + d.call_rest[clampi(e.difficulty_mode, 0, d.call_rest.size() - 1)])


static func _crouch(list: Array) -> void:
	for o: Variant in list:
		var en: Enemy = o if is_instance_valid(o) else null  # 그사이 쓰러져 사라진 졸병
		if en != null and en.reaction:
			en.reaction.jolt(Vector2.DOWN, TroopFlinch.data().crouch_deep)


static func _begin_rush(e: Enemy, s: Array, now: float, d: TroopMoraleData) -> void:
	s[0] = Phase.RUSH
	s[1] = now + d.rush_time
	_release(s)
	if not (s[5] as Array).is_empty() or BeatCall.seen(e, d):  # 안 보이는 북은 다음 무리를 앞당기지도 않는다
		BeatCall.go(s[5], now, d)
	if e.has_meta(CALLED):
		TroopLink.strike(e, 1)
		if (s[5] as Array).any(func(q: GruntSquads.Squad) -> bool: return q.inside):
			_spent(e, now, d)
	s[5] = []
	for o: Variant in s[2]:
		var en: Enemy = o if is_instance_valid(o) else null  # 그사이 쓰러져 사라진 졸병
		if en != null and not en.health.is_dead() and not BeatCall.waits(en):  # 못 들어온 무리는 줄에 그대로
			en.boost(d.rush_mult, d.rush_time)


static func _to_rest(e: Enemy, s: Array, now: float, d: TroopMoraleData, broke := false) -> void:
	if broke:
		_sit_called(e, now, d)
	cut(e)
	s[0] = Phase.REST
	s[1] = now + d.rest_time
	s[2] = []


## 부르던 북이 끊겼다: 머리 위 표시가 두 동강 나고, 불린 무리가 그 자리에 주저앉는다.
static func _sit_called(e: Enemy, now: float, d: TroopMoraleData) -> void:
	if not e.has_meta(CALLED):
		return
	_spent(e, now, d)
	var sat := 0
	for o: Variant in e.get_meta(CALLED):
		var en: Enemy = o if is_instance_valid(o) else null
		if en != null and not en.health.is_dead():
			sat += int(TroopFlinch.sit(en, now, d))
	if sat > 0:
		BufferMark.snap(e)


## 북잡이가 쓰러졌다 (TroopFlinch.on_died).
static func fell(e: Enemy) -> void:
	var s: Array = e.get_meta(META, [])
	if not s.is_empty() and EnemyAttack.now_sec() <= float(s[1]):
		_sit_called(e, EnemyAttack.now_sec(), TroopFlinch.data())
	cut(e)


## 몰려옴을 바로 끊는다 (버퍼가 쓰러졌거나 끊김): 받던 졸병의 빨라짐을 거둔다.
static func cut(e: Enemy) -> void:
	e.remove_meta(CALLED)
	var s: Array = e.get_meta(META, [])
	if s.is_empty():
		return
	_release(s)
	s[5] = []
	var d := TroopFlinch.data()
	if int(s[0]) == Phase.RUSH and _owner and _owner.get_ref() == e:  # 늦게 깨어난 북잡이가 다른 북의 몰아침도 빨라짐도 끊지 않게 (제 빨라짐은 그때 이미 끝났다)
		BeatCall.stop()
		for o: Variant in s[2]:
			var en: Enemy = o if is_instance_valid(o) else null  # 그사이 쓰러져 사라진 졸병
			if en != null and is_equal_approx(en._boost, d.rush_mult):
				en._boost_left = 0.0
	s[0] = Phase.REST
	s[2] = []
	s[5] = []
