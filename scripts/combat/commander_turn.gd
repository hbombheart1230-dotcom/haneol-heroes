class_name CommanderTurn
extends RefCounted
## 적장 공격 차례 (사용자 12-25 "예고나 공격 순서도 맞춰 달라"): 하나 예고 → 침 → 다음. 값은 CommanderSpacingData.
##   근접 예고는 한 번에 하나: 다른 적장의 근접 예고 (이어치기 포함)가 떠 있으면 기다린다. 근접 공격은 모두 영웅을 겨눠 둘이 뜨면 도형이 거의 겹친다.
##     앞 예고 도형과 안 겹치고 앞 것이 친 뒤 beat초 넘게 지나 치는 수면 함께 떠도 된다.
##   사격은 바닥 도형이 아니라 줄이라 치는 사이(strike_gap)만 본다 (12-10 그대로).
##   한 바퀴: 살아 있는 적장이 저마다 한 번씩 치면 round_rest초 새 예고가 없다 — 반격할 틈.
## 졸병·대장은 기다리지 않는다. 미룸은 앞 예고가 끝날 때까지뿐.

static var _strikes := {}
static var _struck := {}
static var _rest_until := -INF
## 시험·시뮬 셈: "round" 한 바퀴 · "wait" 기다린 틱.
static var counts := {}


static func reset() -> void:
	_strikes = {}
	_struck = {}
	_rest_until = -INF
	counts = {}


## CommanderFormation.refresh가 시각마다 한 번: 누가 쳤나 보고 한 바퀴를 센다.
static func watch(members: Array[Enemy], now: float, fresh: bool) -> void:
	if fresh:
		_strikes = {}
		_struck = {}
		_rest_until = -INF
	var alive := 0
	var done := 0
	for e in members:
		if e.attack == null or not CommanderSpacing.yields(e):
			continue
		var id := e.get_instance_id()
		var n := int(e.attack.strikes)
		if n > int(_strikes.get(id, n)):
			_struck[id] = true
		_strikes[id] = n
		alive += 1
		done += int(_struck.has(id))
	if alive >= 2 and done >= alive:
		_struck = {}
		_rest_until = now + CommanderSpacing.data().round_rest
		counts["round"] = int(counts.get("round", 0)) + 1


## 적장 e가 새 예고를 미뤄야 하나 (CommanderSpacing.holds, 대장·졸병은 부르지 않는다).
static func holds(e: Enemy) -> bool:
	var p := MetaRef.valid(e.target) as Player
	CommanderFormation.refresh(e.get_tree(), p)
	var d := CommanderSpacing.data()
	if FightSense.now() < _rest_until:
		return _wait()
	var a := e.attack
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
		if telling and (mine - CommanderSpacing.strike_in(b) < d.beat or p == null or overlaps(e, p, b)):
			return _wait()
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
