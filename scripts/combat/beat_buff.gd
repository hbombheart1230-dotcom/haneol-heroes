class_name BeatBuff
extends RefCounted
## ② 늘 켜진 걸음 ×1.3 대신 박자 (EnemyAura가 ally_speed_mult가 있는 버퍼마다 매 틱 부른다):
## 몸짓 0.5초 → 받는 졸병이 함께 몸을 낮춤 → 1.5초 ×1.5로 몰려옴 → 쉼. 몸짓 중에 버퍼를 치면 끊긴다.
## 줄에서 기다리던 무리는 차례를 앞당겨 들어온다 (BeatCall). 부를 무리가 없으면 몸을 낮추지 않고 들어온 졸병의 걸음만 빨라진다.
## 화면에 박자형 힘은 한 번에 하나 (몸짓·몰려옴 중인 버퍼가 있으면 다른 버퍼는 기다림). 받는 졸병은 몸짓 시작에 한 번만 모은다.

enum Phase { REST, CUE, RUSH }
const META := &"beat_state"  ## [단계, 끝 시각, 받는 졸병들, 몸짓 시작 체력, 낮춤 두 번째 했나, 부른 무리들]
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
	return left >= -0.1 and left <= d.cue_time + d.rush_time + 0.1  # 끝난 기록이나 시계가 되감긴 묵은 기록은 아님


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
			if waited >= 0.0 and _can_begin(e, now) and not _pair_first(e, waited, d) and (waited >= d.call_wait or not BeatCall.waits_for(e, now, d.call_wait - waited, d)):
				_begin_cue(e, a, s, now, d)
		Phase.CUE:
			if _broken(e, int(s[3])) or now > float(s[1]) + 0.3:  # 얼어 있다 늦게 깨어난 몸짓도 끊긴 것
				_to_rest(e, s, now, d)
			else:
				if not bool(s[4]) and now >= float(s[1]) - d.cue_time * 0.5:
					s[4] = true
					if not (s[5] as Array).is_empty():
						_crouch(s[2])  # 한 번 더 눌러 내려앉은 채 버팀
				if now >= float(s[1]):
					_begin_rush(e, s, now, d)
		Phase.RUSH:
			if now >= float(s[1]):
				_to_rest(e, s, now, d)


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
	s[0] = Phase.CUE
	s[1] = now + d.cue_time
	var called := BeatCall.pick(heard, now, d) if BeatCall.seen(e, d) else []
	near = heard.filter(func(o: Enemy) -> bool: return called.has(GruntSquads.squad_of(o.brain.id)) if BeatCall.waits(o) else near.has(o))
	s[2] = near
	s[3] = e.health.current
	s[4] = false
	s[5] = called
	_owner = weakref(e)
	TroopLink.pose(e)  # 북 치는 몸짓 (북 멘 적만), 나머지는 움찔로 몸짓
	if e.reaction:
		e.reaction.jolt(Vector2.UP)
	if not called.is_empty():
		_crouch(near)


static func _crouch(list: Array) -> void:
	for o: Variant in list:
		var en: Enemy = o if is_instance_valid(o) else null  # 그사이 쓰러져 사라진 졸병
		if en != null and en.reaction:
			en.reaction.jolt(Vector2.DOWN, TroopFlinch.data().crouch_deep)


static func _begin_rush(e: Enemy, s: Array, now: float, d: TroopMoraleData) -> void:
	s[0] = Phase.RUSH
	s[1] = now + d.rush_time
	if not (s[5] as Array).is_empty() or BeatCall.seen(e, d):  # 안 보이는 북은 다음 무리를 앞당기지도 않는다
		BeatCall.go(s[5], now, d)
	s[5] = []
	for o: Variant in s[2]:
		var en: Enemy = o if is_instance_valid(o) else null  # 그사이 쓰러져 사라진 졸병
		if en != null and not en.health.is_dead() and not BeatCall.waits(en):  # 못 들어온 무리는 줄에 그대로
			en.boost(d.rush_mult, d.rush_time)


static func _to_rest(e: Enemy, s: Array, now: float, d: TroopMoraleData) -> void:
	cut(e)
	s[0] = Phase.REST
	s[1] = now + d.rest_time
	s[2] = []


## 몰려옴을 바로 끊는다 (버퍼가 쓰러졌거나 끊김): 받던 졸병의 빨라짐을 거둔다.
static func cut(e: Enemy) -> void:
	var s: Array = e.get_meta(META, [])
	if s.is_empty():
		return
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
