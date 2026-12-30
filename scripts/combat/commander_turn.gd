class_name CommanderTurn
extends RefCounted
## 적장 공격 차례 (사용자 12-25 "예고나 공격 순서도 맞춰 달라"): 하나 예고 → 침 → 다음. 값은 CommanderSpacingData.
##   근접 예고는 한 번에 하나: 다른 적장의 근접 예고 (이어치기 포함)가 떠 있으면 기다린다. 근접 공격은 모두 영웅을 겨눠 둘이 뜨면 도형이 거의 겹친다.
##     어려움·지옥은 앞 예고 도형과 안 겹치고 앞 것이 친 뒤 beat초 넘게 지나 치는 수면 함께 떠도 된다 (beat_over초 넘게 지나면 도형이 겹쳐도: 앞 것이 치고 나면 비는 자리).
##   사격은 바닥 도형이 아니라 줄이라 치는 사이(strike_gap)만 본다 (12-10 그대로).
##   이어치기·대장과 때가 겹치면 (둘 다 기다리지 않는다) 나중에 칠 중장의 예고가 느리게 찬다 (stagger).
##   한 바퀴: 살아 있는 적장이 저마다 한 번씩 치면 round_rest초 새 예고가 없다 — 반격할 틈.
##   돌진은 화면에 한 번에 하나: 다른 적장의 돌진 (기마는 찌르기도)이 끝나고 rush_gap초 뒤에 다음 돌진 예고. 기다리는 기마는 옆으로 돈다 (GallopRun).
## 졸병·대장은 기다리지 않는다. 미룸은 앞 예고가 끝날 때까지뿐.

static var _strikes := {}
static var _struck := {}
static var _rest_until := -INF
## 돌진한 적장 번호 → 다음 돌진이 될 시각.
static var _rush := {}
## 시험·시뮬 셈: "round" 한 바퀴 · "wait" 기다린 틱.
static var counts := {}


static func reset() -> void:
	_strikes = {}
	_struck = {}
	_rest_until = -INF
	_rush = {}
	counts = {}


## CommanderFormation.refresh가 시각마다 한 번: 누가 쳤나 보고 한 바퀴를 센다.
static func watch(members: Array[Enemy], now: float, fresh: bool, delta: float) -> void:
	if fresh:
		_strikes = {}
		_struck = {}
		_rest_until = -INF
		_rush = {}
	watch_rush(members, now)
	var alive := 0
	var done := 0
	var boss := false
	for e in members:
		boss = boss or e.data.is_boss
		if e.attack == null or not CommanderSpacing.yields(e):
			continue
		var id := e.get_instance_id()
		var n := int(e.attack.strikes)
		if n > int(_strikes.get(id, n)):
			_struck[id] = true
		_strikes[id] = n
		alive += 1
		done += int(_struck.has(id))
	if not fresh:
		stagger(members, minf(delta, 1.0 / 30.0))  # 한꺼번에 되감기지 않게
	if alive >= 2 and done >= alive:
		_struck = {}
		_rest_until = now + (0.0 if boss else CommanderSpacing.data().rest_for(members[0].difficulty_mode))  # 대장 싸움은 대장의 틈(그로기·박자)이 따로 있다
		counts["round"] = int(counts.get("round", 0)) + 1


## 적장 e가 새 예고를 미뤄야 하나 (CommanderSpacing.holds, 대장·졸병은 부르지 않는다).
static func holds(e: Enemy) -> bool:
	var p := MetaRef.valid(e.target) as Player
	CommanderFormation.refresh(e.get_tree(), p)
	var d := CommanderSpacing.data()
	if own_rest(e):
		return _wait()
	var long := _waited(e) > d.hold_max  # 오래 기다렸다: 때 겹침·돌진만 보고 나간다 (영영 못 치는 적장이 없게)
	if not long and (FightSense.now() < _rest_until or _crowd_wait(e, d) or _owes(e, p)):
		return _wait()
	var a := e.attack
	if is_rush(e) and rush_busy(e, FightSense.now()):
		return _wait()
	var mine := CommanderSpacing.strike_in_new(a)
	for o in CommanderFormation.members:
		if o == e or not is_instance_valid(o) or o.attack == null:
			continue
		var b := o.attack
		var telling := b.state == EnemyAttack.State.WINDUP
		if a.is_shoot() or b.is_shoot():
			if telling and CommanderSpacing.clashes(mine, CommanderSpacing.strike_in(b), d.strike_gap):
				return _wait()
			continue
		if b.is_chaining() and b.since_strike() < d.chain_wait:
			return _wait()  # 이어치기 사이
		if not telling:
			continue
		if long:
			if CommanderSpacing.clashes(mine, CommanderSpacing.strike_in(b), d.strike_gap) or stacks(e, p, o, true):
				return _wait()
			continue
		if o.data.is_boss and e.difficulty_mode >= 1:  # 어려움·지옥의 대장 예고 중: 치는 때만 어긋나게 (중장이 다 멈춰 대장 싸움이 느슨해지지 않게)
			if CommanderSpacing.clashes(mine, CommanderSpacing.strike_in(b), d.strike_gap):
				return _wait()
			continue
		if stacks(e, p, o, false):
			return _wait()
		var after := mine - CommanderSpacing.strike_in(b)
		if after < d.beat or p == null or e.difficulty_mode < 1 or (after < (d.beat_over if e.difficulty_mode < 2 else d.beat_over_hell) and overlaps(e, p, b)):
			return _wait()
	return false


const RUSHED := &"turn_own_rush_at"


## 친 순간 (CommanderBeat.on_result): 제 돌진·피한 자리 이어치기였으면 때를 적는다.
static func note_own(e: Enemy) -> void:
	if e.attack.data.kind == EnemyAttackData.Kind.CHARGE or e.attack.data.has_meta(CommanderKit.READ):
		e.set_meta(RUSHED, FightSense.now())


## 쥔 공격이 제 돌진·이어치기 바로 뒤에는 쉬는 공격인가 (EnemyAttackData.rest_after_rush).
static func own_rest(e: Enemy) -> bool:
	var rest := e.attack.data.rest_after_rush if e.attack and e.attack.data else 0.0
	return rest > 0.0 and TellTurn.data().on and e.has_meta(RUSHED) and FightSense.now() - float(e.get_meta(RUSHED)) < rest


## 적장끼리 큰 도형이 한자리에 포개지나 (12-28, 어려움·지옥도): 앞 것이 칠 때까지 chief_left초 넘게 남았고 도형이 겹친다. 대장 예고는 대장 규칙대로.
static func stacks(e: Enemy, p: Player, o: Enemy, long: bool) -> bool:
	var t := TellTurn.data()
	if not t.on or p == null or o.data.is_boss:
		return false
	return CommanderSpacing.strike_in(o.attack) > (t.chief_left_long if long else t.at(t.chief_left, e.difficulty_mode)) and overlaps(e, p, o.attack)


## 치는 때가 겹친 두 예고: 비켜 주는 쪽 (대장 아님) 가운데 나중에 칠 것의 예고 시계를 늦춘다. 그림·동작도 같은 시계라 함께 느려진다.
static func stagger(members: Array[Enemy], delta: float) -> void:
	var d := CommanderSpacing.data()
	if not d.form_on or d.stall <= 0.0:
		return
	var tells := members.filter(func(e: Enemy) -> bool: return e.attack != null and e.attack.state == EnemyAttack.State.WINDUP and not e.is_frozen() and not e.is_stunned())
	for i in tells.size():
		for j in range(i + 1, tells.size()):
			var a: Enemy = tells[i]
			var b: Enemy = tells[j]
			var x := CommanderSpacing.strike_in(a.attack)
			var y := CommanderSpacing.strike_in(b.attack)
			if not CommanderSpacing.clashes(x, y, d.strike_gap):
				continue
			var late := a if x > y or (x == y and a._seed_id() > b._seed_id()) else b
			if not CommanderSpacing.yields(late):
				late = b if late == a else a
			if CommanderSpacing.yields(late) and not late.attack._holding and 1.0 - late.attack._timer / maxf(late.attack._windup_total, 0.001) < d.stall_until:  # 진짜 시계로 (지옥 늦춤은 그림의 진행만 멎는다, LateStop)
				late.attack._timer += delta * d.stall
				counts["stall"] = int(counts.get("stall", 0)) + 1


const CROWD := &"turn_crowd_from"


## 겹친 채 서서 예고하지 않게: 벌어질 틈을 crowd_wait초까지 준다.
static func _crowd_wait(e: Enemy, d: CommanderSpacingData) -> bool:
	if BossRanks.on(CommanderFormation.members):
		return BossRanks.crowd_wait(e)
	if not CommanderFormation.crowded(e, d.crowd_k):
		e.remove_meta(CROWD)
		return false
	var now := FightSense.now()
	if not e.has_meta(CROWD):
		e.set_meta(CROWD, now)
	return now - float(e.get_meta(CROWD)) < d.crowd_wait * d.mode_mult(e.difficulty_mode)


const WAIT := &"turn_wait"


## 이어서 기다린 시간 (문을 물은 틈이 0.3초 넘으면 새로 셈: 그사이 쳤거나 사거리 밖).
static func _waited(e: Enemy) -> float:
	var now := FightSense.now()
	var m: Array = e.get_meta(WAIT, [now, now])
	if now - float(m[1]) > 0.3 or now < float(m[1]):
		m = [now, now]
	e.set_meta(WAIT, [m[0], now])
	return now - float(m[0])


## 이번 바퀴에 이미 쳤고, 아직 못 친 적장이 칠 채비가 됐으면 차례를 내준다.
static func _owes(e: Enemy, p: Player) -> bool:
	if p == null or not _struck.has(e.get_instance_id()):
		return false
	for o in CommanderFormation.members:
		if o == e or not is_instance_valid(o) or o.attack == null or not CommanderSpacing.yields(o) or _struck.has(o.get_instance_id()):
			continue
		if o.attack.state == EnemyAttack.State.READY and o.attack.cooldown_left() <= 0.0 and not o.is_stunned() and not o.is_frozen() \
				and o.global_position.distance_to(p.global_position) <= o.attack.data.trigger_range:
			return true
	return false


## 지금 쥔 공격이 돌진인가 (길게 달려드는 것: 돌진, 기마의 찌르기).
static func is_rush(e: Enemy) -> bool:
	var k := e.attack.data.kind if e.attack and e.attack.data else EnemyAttackData.Kind.SLAM
	return k == EnemyAttackData.Kind.CHARGE or (k == EnemyAttackData.Kind.THRUST and GallopRun.data_of(e) != null)


## 돌진 예고·달리는 중이면 끝 시각을 계속 미룬다 (끝난 뒤 rush_gap초가 남는다).
static func watch_rush(members: Array[Enemy], now: float) -> void:
	for e in members:
		var id := e.get_instance_id()
		var running := e.is_charging() and now <= float(_rush.get(id, -INF))  # 예고부터 본 돌진만 (평타의 짧은 내딛기는 아님)
		if running or (e.attack and e.attack.state == EnemyAttack.State.WINDUP and is_rush(e)):
			_rush[id] = now + CommanderSpacing.data().rush_gap


## 다른 적장의 돌진이 아직 안 끝났나 (끝난 뒤 rush_gap초까지).
static func rush_busy(e: Enemy, now: float) -> bool:
	for id: int in _rush:
		if id != e.get_instance_id() and now < float(_rush[id]):
			return true
	for o in CommanderFormation.members:  # 같은 틱에 먼저 시작한 돌진 (watch_rush는 시각마다 한 번)
		if o != e and is_instance_valid(o) and o.attack and o.attack.state == EnemyAttack.State.WINDUP and is_rush(o):
			return true
	return false


static func _wait() -> bool:
	counts["wait"] = int(counts.get("wait", 0)) + 1
	return true


## 지금 시작하면 그 도형이 떠 있는 예고 b와 겹치나. 둘 다 제 도형 안에 영웅이 있으면 볼 것도 없이 겹침.
static func overlaps(e: Enemy, p: Player, b: EnemyAttack) -> bool:
	if b.contains(p.global_position):
		return true  # 새 근접 예고는 늘 영웅을 겨눈다
	var a := e.attack
	var d := a.data
	var from := e.global_position
	var to := p.global_position
	var steps := 6
	if d.kind == EnemyAttackData.Kind.SLAM:
		for i in 12:
			if b.contains(to + Vector2.from_angle(TAU * i / 12.0) * d.radius * 0.8):
				return true
		return false
	var dir := (to - from).normalized()
	var reach := d.radius if d.kind in [EnemyAttackData.Kind.CONE, EnemyAttackData.Kind.SHOCKWAVE] else d.length
	var side := dir.orthogonal() * (d.width * 0.4 if reach == d.length else 0.0)
	for i in range(1, steps + 1):
		var q := from + dir * reach * i / steps
		if b.contains(q) or b.contains(q + side) or b.contains(q - side):
			return true
	return false
