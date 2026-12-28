class_name BossEscort
extends RefCounted
## 대장과 호위 (BossEscortData, 12-25): 광폭이 부른 호위 하나가 대장의 약점을 메운다. BossStaging이 매 틱 tick.
##   보통: 끼어들지 않는다. 대장이 큰 공격을 할 때는 광폭 중에도 비켜선다 (BossHush.keep_dist).
##   어려움: 대장의 빈틈 — 그로기가 끝난 직후, 큰 공격이 지나간 뒤 — 에 제 줄 공격 한 타.
##   지옥: 호위가 쓰러지면 나와 있는 다른 적장이 잇고 (BossEscortHeir), 정해진 겹침 하나. 대장이 치기 lead초 전에 예고를 시작한다. 대장 공격을 피하는 쪽과 호위 줄을 피하는 쪽이 같을 때만.
## 묶기·끌기·디버프·필살 동안과 뒤에는 안 하고, 다른 적장의 예고와는 적장 차례대로 (turn_free). 바닥 줄은 어느 난이도든 보인다.

const STATE := &"boss_escort"
const MINE := &"boss_escort_attack"
const CAME := &"boss_escort_called"
## 호위가 제 공격을 미루고 기다리는 중 (이때까지, 초): 이어 노리기 (LandingRead)도 이 적은 안 고른다.
const WAIT := &"boss_escort_wait"
## 끼어든 수 (시험·시뮬 셈): cover · overlap · side (피하는 쪽이 달라 넘김).
static var counts := {}
## 돌진·찌르기의 양옆 띠가 터지고 난 초 (BossFeelData.lane_flanks).
const AFTER_BANDS := 0.15
## 표시로 끄는 수(묵포공 접기)는 BossFairGate가 몰라서, 회복이 끝나고 이만큼(초) 메우지 않는다.
const AFTER_PULL := 1.0
## 묶기·필살 뒤 쉼이 끝나고도 빈틈을 이만큼(초)은 들고 있는다.
const KEEP := 2.0


static func data_of(boss: Enemy) -> BossEscortData:
	var c := BossFrameCalls.data_of(boss) if boss and boss.data and boss.data.is_boss else null
	return c.escort if c else null


## 광폭이 부른 이 적이 살아 있는 대장의 호위인가.
static func is_escort(e: Enemy) -> bool:
	if e == null or e.data == null or not (e.has_meta(BossFrenzyRoar.SUMMONED) or e.has_meta(BossEscortHeir.HEIR)) or not e.is_inside_tree():
		return false
	for b: Enemy in e.get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):
		var d := data_of(b)
		if d and (d.id == e.data.id or e.has_meta(BossEscortHeir.HEIR)) and b.health and not b.health.is_dead():
			return true
	return false


## 이 전장의 호위 자료 (정예 또는 중장, 배율 전). 없으면 null.
static func enemy_of(sp: EnemySpawner, d: BossEscortData) -> EnemyData:
	var own := BossFrenzyRoar.stage_elite(sp)
	if own and own.id == d.id:
		return own
	for m in BossFrenzyRoar.mid_pool(sp):
		if m.id == d.id:
			return m
	return null


static func find(sp: EnemySpawner, d: BossEscortData) -> Enemy:
	for c in sp.get_children():
		var e := c as Enemy
		if e and e.data and e.data.id == d.id and e.has_meta(BossFrenzyRoar.SUMMONED) and e.health and not e.health.is_dead() and not e.is_queued_for_deletion():
			return e
	return null


static func tick(boss: Enemy, sp: EnemySpawner) -> void:
	if boss.difficulty_mode < 1 or sp == null or boss.attack == null or boss.health == null or boss.health.is_dead():
		return
	var d := data_of(boss)
	if d == null:
		return
	if not boss.has_meta(CAME) and boss.health.percent() <= d.arrive_hp and boss.phase_invuln <= 0.0:
		boss.set_meta(CAME, true)
		BossFrenzyRoar.queue_mid(boss, enemy_of(sp, d), 1)
	var now := EnemyAttack.now_sec()
	if not boss.has_meta(STATE):
		boss.set_meta(STATE, {"broken": false, "big": false, "open": -INF, "cover_at": -INF, "over_at": now, "serial": -1})
	var s: Dictionary = boss.get_meta(STATE)
	var a := boss.attack
	_tidy(s)
	_yield_follow(a, d, s)
	var winding := a.state == EnemyAttack.State.WINDUP
	var broken := BossBreak.broken(boss)
	var idle := resting(a)
	if winding and (BigHit.is_big(a.data) or named(a, d) or now >= float(s["cover_at"]) + d.any_after):  # 큰 공격이 오래 안 나왔으면 아무 공격 뒤나
		s["big"] = true  # 사슬이 끝나 쉴 때까지 들고 있는다 (연속기 한가운데가 빈틈으로 보이지 않게)
	if (bool(s["broken"]) and not broken) or (bool(s["big"]) and idle and not broken):
		s["open"] = now + d.cover_time
	if a.state == EnemyAttack.State.RECOVER and controls(a.data):
		s["cover_at"] = maxf(float(s["cover_at"]), now + AFTER_PULL)
	if idle or broken:
		s["big"] = false
	s["broken"] = broken
	var still := broken or quiet(boss)
	BossEscortHeir.tick(boss, sp, d, s, now, still)
	if still:
		s.erase("held")
		_ready(sp, d, s, now, boss)  # 그로기(영웅의 보상)와 쉼 동안 호위도 가만히 있다가, 끝난 직후를 메운다
		_twins_wait(sp, d, now)
		if now < float(s["open"]):
			s["open"] = maxf(float(s["open"]), now + KEEP)  # 쉼 동안 빈틈이 닫히지 않게
		return
	var hell := DifficultyGate.hell(boss.difficulty_mode)
	var gap := (bool(s["big"]) or now < float(s["open"])) and now >= float(s["cover_at"])
	if not idle and (gap or (hell and now >= float(s["over_at"]))):
		_ready(sp, d, s, now, boss)  # 빈틈이나 겹칠 타가 곧 온다: 제 공격을 새로 시작하지 않고 기다린다
	if winding:
		if not hell or now < float(s["over_at"]) or int(s["serial"]) == a.windup_serial or not fits(a, d, now >= float(s["over_at"]) + d.any_after):
			return
		if CommanderSpacing.strike_in(a) <= d.lead:
			if _go(sp, d, s, a):  # 못 했으면 대장이 칠 때까지 다시 본다 (호위의 타는 늘 0.7초 넘게 뒤)
				s["serial"] = a.windup_serial  # 한 예고에는 한 번만
				s["over_at"] = now + d.overlap_every
				s["cut"] = a.windup_serial
				s["rested"] = false
				_count("overlap")
	elif idle and gap and not BossReentry.active(boss):  # 물러났다 뛰어드는 것을 쉼으로 막지 않는다
		if _go(sp, d, s, null):
			var rest := cover_rest(sp, d)
			BossEscortWalk.give_way(boss, BossEscortHeir.holder(sp, d), sp.target.global_position, rest, d)
			a.hold(rest)  # 메우는 동안 대장은 쉰다: 예고도 돌진도 하나씩 (쿨이 아니라 멈춤: 내닫기 직후 노리기 hurry가 못 깎게)
			s["cover_at"] = now + (d.cover_every_hell if hell else d.cover_every)
			s["open"] = -INF
			_count("cover")


## 묶기·끌기·디버프 동안과 그 뒤 쉼, 필살·광폭 첫 기술, 광폭 외침: 호위도 가만히.
static func quiet(boss: Enemy) -> bool:
	return BossFairGate.resting(boss) or BossDebuff.quiet(boss) or BossBigBeat.active(boss) or BossFrenzySkill.running(boss) or BossFrenzySkill.quiet(boss) \
			or BossFrenzyRoar.roaring(boss) or boss.phase_invuln > 0.0


## 순수: 대장이 쉬는 때인가 — 이어질 타가 없는 회복 중이거나, 다음 공격을 기다리는 중 (평타를 끼우려는 참은 아님).
static func resting(a: EnemyAttack) -> bool:
	if a.state == EnemyAttack.State.RECOVER:
		return a.data.marks == null and a.since_strike() >= FlankWait.after(a, AFTER_BANDS) and (a.data.follow_up == null or a._skip_follow)  # 늦게 터지는 표시·양옆 띠가 끝난 뒤
	return a.state == EnemyAttack.State.READY and not a.is_chaining() and not (a.basic and a.basic.waiting())


## 순수: 정해진 겹침을 붙일 타인가 — 그 기술이고, 묶거나 끄는 수가 아니고, 연속기면 둘째 타부터 (첫 타만 보고 끊기지 않게).
## 남은 이어치기는 건너뛴다 (_yield_follow: 호위의 타가 그 자리를 대신한다). any = 정해진 기술이 오래 안 나왔다: 아무 기술에나.
static func fits(a: EnemyAttack, d: BossEscortData, any: bool = false) -> bool:
	if a.data == null or a.data.damage <= 0 or controls(a.data) or not (named(a, d) or (any and plain(a.data))):
		return false
	return a._chain_hit or a.data.follow_up == null or a.data.follow_if_evaded or StringName(a.data.follow_up.move_name) != StringName(a.data.move_name)


## 순수: 바닥 표시도 양옆 띠도 없는 공격인가 (늦게 터지는 것은 same_way가 피하는 쪽을 못 본다).
static func plain(d: EnemyAttackData) -> bool:
	return d.marks == null and (d.no_lane_flanks or not d.kind in [EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.THRUST])


## 겹친 대장의 타가 떨어지면 이어치기를 건너뛰고 잠깐 쉰다 (호위의 타와 대장의 다음 타가 한 순간에 오지 않게).
static func _yield_follow(a: EnemyAttack, d: BossEscortData, s: Dictionary) -> void:
	if int(s.get("cut", -1)) != a.windup_serial:
		return
	if a.state == EnemyAttack.State.RECOVER:
		a._skip_follow = true
		if not bool(s.get("rested", false)):
			s["rested"] = true
			a.hold(d.rest)


## 호위가 제 공격을 새로 시작하지 않고 기다리게 한다 (아직 쉬는 중일 때만). wait_max초를 기다리고도 못 끼어들었으면 풀어서 제 공격을 한 번 하게 한다.
static func _ready(sp: EnemySpawner, d: BossEscortData, s: Dictionary, now: float, boss: Enemy) -> void:
	var e := BossEscortHeir.holder(sp, d)
	if e == null or e.attack == null or e.attack.state != EnemyAttack.State.READY or e.attack.is_chaining():
		s.erase("held")
		return
	if not s.has("held") or now - float(s.get("held_seen", now)) > 0.3:  # 한동안 안 기다렸으면 새로 센다
		s["held"] = now
	s["held_seen"] = now
	if now - float(s["held"]) <= d.wait_max:
		_wait(e, now)
		BossEscortWalk.call_over(e, boss, now)


static func _wait(e: Enemy, now: float) -> void:
	e.attack._cooldown = maxf(e.attack._cooldown, 0.2)
	e.set_meta(WAIT, now + 0.1)


static func waiting(e: Enemy) -> bool:
	return e.has_meta(WAIT) and EnemyAttack.now_sec() < float(e.get_meta(WAIT))


## 광폭이 같은 정예를 하나 더 부르는 전장 (만주·요동·쓰시마·4군·초충도): 메우는 것은 하나지만, 그로기와 쉼에는 그 짝도 가만히 있는다.
static func _twins_wait(sp: EnemySpawner, d: BossEscortData, now: float) -> void:
	var first := BossEscortHeir.holder(sp, d)
	for c in sp.get_children():
		var e := c as Enemy
		if e and e != first and e.data and e.data.id == d.id and e.has_meta(BossFrenzyRoar.SUMMONED) and e.health and not e.health.is_dead() \
				and e.attack and e.attack.state == EnemyAttack.State.READY and not e.attack.is_chaining():
			_wait(e, now)


## 빈틈을 메우는 동안 대장이 쉬는 초: 호위의 예고 + 돌진.
static func cover_rest(sp: EnemySpawner, d: BossEscortData) -> float:
	var e := BossEscortHeir.holder(sp, d)
	return d.windup + 0.1 + (e.attack.data.charge_time if e and e.attack and e.attack.data.kind == EnemyAttackData.Kind.CHARGE else 0.0)


## 순수: 지금 공격(사슬이면 그 첫 타)이 정해 둔 그 기술인가.
static func named(a: EnemyAttack, d: BossEscortData) -> bool:
	var head: EnemyAttackData = a.get_meta(BossPatternPicker.HEAD) if a.has_meta(BossPatternPicker.HEAD) else a.data
	return head != null and d.move != &"" and StringName(head.move_name) == d.move


static func controls(d: EnemyAttackData) -> bool:
	return (d.marks != null and d.marks.pull_to_line > 0.0) or d.kind == EnemyAttackData.Kind.PULL or d.pull_distance > 0.0 or d.push_distance > 0.0 or d.root_time > 0.0


## 호위의 한 타를 지금 예고부터. over = 겹칠 대장의 공격 (null = 빈틈 메우기).
static func _go(sp: EnemySpawner, d: BossEscortData, s: Dictionary, over: EnemyAttack) -> bool:
	var e := BossEscortHeir.holder(sp, d)
	var p := MetaRef.valid(sp.target) as Player
	if e == null or p == null or not _free(e, sp, d):
		return false
	var src := source_of(e, d)  # 거리와 자리는 원본으로 보고, 사본은 정말 칠 때만 (대장이 칠 때까지 틱마다 다시 본다)
	if src == null or e.global_position.distance_to(p.global_position) > reach_of(src):
		return false
	if not has_room(sp, p.global_position, e.global_position, over) or (over and not same_way(over, p.global_position, e.global_position, sp)):
		_count("side")
		return false
	var a := e.attack
	var was := a.data
	if not AttackSwap.pair(a, cut(src, d)):
		return false
	# 돌진은 화면에 한 번에 하나, 다른 적장의 예고와는 적장 차례와 같은 규칙으로 (CommanderTurn)
	if (CommanderTurn.is_rush(e) and CommanderTurn.rush_busy(e, FightSense.now())) or not turn_free(e, p, over != null):
		AttackSwap.restore(a, was)
		return false
	var cool := a._cooldown
	a._cooldown = 0.0
	var lead := [a.lead_k, a.shot_lead_k]  # 앞질러 겨누지 않는다: 피한 자리로 휘어 들어오면 피하는 쪽이 달라진다
	a.lead_k = 0.0
	a.shot_lead_k = 0.0
	var on := a.begin_windup(e.global_position, p)
	a.lead_k = lead[0]
	a.shot_lead_k = lead[1]
	if not on:
		a._cooldown = cool
		AttackSwap.restore(a, was)
		return false
	EnemyActions.on_windup(e)
	a.late_hold = 0.0
	a.set_meta(TellShowData.RINGED, a.data)  # 바닥 줄은 처음부터 보인다 (대장 예고에 가려 놓치지 않게)
	s["who"] = weakref(e)
	s["was"] = was
	s.erase("held")
	return true


## 끊긴 뒤 그 한 타가 남아 제 차례처럼 다시 나가지 않게 되돌린다.
static func _tidy(s: Dictionary) -> void:
	if not s.has("who"):
		return
	var e := (s["who"] as WeakRef).get_ref() as Enemy
	if e and e.attack and e.attack.state == EnemyAttack.State.WINDUP:
		return
	if e and e.attack and e.attack.state == EnemyAttack.State.READY and e.attack.data and e.attack.data.has_meta(MINE):
		AttackSwap.restore(e.attack, s["was"])
	if e == null or e.attack == null or e.attack.state == EnemyAttack.State.READY:
		s.erase("who")
		s.erase("was")


static func _free(e: Enemy, sp: EnemySpawner, d: BossEscortData) -> bool:
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.READY or a.is_chaining() or a.hold_left > 0.0 or e.is_stunned() or e.is_frozen() or SpawnEntry.rising(e) \
			or FightSense.on_screen(sp, e.global_position, d.edge) == 0:  # 몸이 화면 끝에 잘린 채로는 안 친다 (누가 치는지 보이게)
		return false
	var pairs := FoePairs.of(sp)
	if pairs and pairs.step != FoePairs.Step.REST:  # 협공 외침부터 짝의 공격까지는 다른 적 모두 새 공격 없음
		return false
	return true


## 다른 적장(대장은 따로 본다)이 예고 중일 때: 겹침이면 안 한다 (예고 셋은 없다). 빈틈이면 치는 때가 strike_gap 넘게 어긋나고,
## 둘 다 근접이면 도형도 안 겹칠 때만.
static func turn_free(e: Enemy, p: Player, over: bool) -> bool:
	var mine := CommanderSpacing.strike_in_new(e.attack)
	for o in CommanderSpacing.commanders(e.get_tree()):
		if o == e or o.data.is_boss or o.attack == null:
			continue
		if over and (o.attack.is_chaining() or (o.attack.state == EnemyAttack.State.RECOVER and o.attack.data.follow_up and not o.attack._skip_follow)):
			return false  # 연속기 사이: 다음 타의 예고가 곧 셋째로 뜬다
		if o.attack.state != EnemyAttack.State.WINDUP:
			continue
		if over or CommanderSpacing.clashes(mine, CommanderSpacing.strike_in(o.attack), CommanderSpacing.data().strike_gap):
			return false
		if not e.attack.is_shoot() and not o.attack.is_shoot() and CommanderTurn.overlaps(e, p, o.attack):
			return false
	return true


## 호위의 제 공격에서 줄 한 타를 뽑은 사본 (난이도 배율은 이미 입은 것, 피해는 적장의 작은 공격 몫). 없으면 null.
static func strike_of(e: Enemy, d: BossEscortData) -> EnemyAttackData:
	var src := source_of(e, d)
	return cut(src, d) if src else null


## 끼어드는 한 타가 닿는 거리.
static func reach_of(src: EnemyAttackData) -> float:
	return src.trigger_range if src.kind == EnemyAttackData.Kind.SHOOT else src.length


## 그 줄 공격의 원본 (사본을 안 만든다).
static func source_of(e: Enemy, d: BossEscortData) -> EnemyAttackData:
	if e.has_meta(BossEscortHeir.HEIR):
		return BossEscortHeir.line_of(e, d)
	for src: EnemyAttackData in e.attack.patterns:
		if src and src.kind == d.kind and src.damage > 0 and not controls(src):
			return src
	return null


static func cut(src: EnemyAttackData, d: BossEscortData) -> EnemyAttackData:
	var c := src.duplicate() as EnemyAttackData
	c.windup = d.windup
	c.follow_up = null
	c.follow_if_evaded = false
	c.follow_if_hit = false
	c.chain_restart = false
	c.marks = null
	c.patch = null
	c.min_range = 0.0
	c.late_hold = 0.0
	c.draw_name = ""
	c.no_lane_flanks = true
	c.width = minf(src.width, d.max_width)
	for m: StringName in [CommanderKit.BIG, CommanderKit.READ]:
		if c.has_meta(m):
			c.remove_meta(m)
	if c.kind != EnemyAttackData.Kind.SHOOT:
		c.set_meta(CommanderKit.FRAC, CommanderKit.data().small_frac_by_level)
		c.set_meta(&"damage_base", 0)
	c.set_meta(MINE, true)
	return c


## 줄 옆으로 걸어 나갈 자리가 한쪽이라도 있나 (구석에서는 끼어들지 않는다).
## over = 겹칠 대장의 공격: 영웅이 그 밖에 있으면 열린 바로 그 자리가 대장 공격 밖이기도 해야 한다 (한쪽은 벽, 한쪽은 대장이면 못 피한다).
static func has_room(sp: EnemySpawner, hero: Vector2, from: Vector2, over: EnemyAttack = null) -> bool:
	var side := (hero - from).normalized().orthogonal() * 75.0
	for q: Vector2 in [hero + side, hero - side]:
		if open_at(sp, q) and (over == null or over.contains(hero) or not over.contains(q)):
			return true
	return false


## 설 수 있는 바닥인가 (전장 안, 벽·바위 아님).
static func open_at(sp: EnemySpawner, q: Vector2) -> bool:
	return sp.bounded(q).distance_to(q) <= 2.0 and not (sp.blocked_check.is_valid() and bool(sp.blocked_check.call(q, 0.0)))


## 순수: 대장 공격 a를 피하는 쪽이 from에서 hero로 오는 줄도 피하는 쪽인가. 가장 가까운 빠질 쪽들 가운데 절반이 넘게 줄을 가로지르면 참.
## 이미 밖에 있으면 줄의 옆 가운데 한쪽이라도 대장 공격 밖이면 참.
## sp를 주면 줄을 가로지르는 가까운 쪽 가운데 하나는 바닥이 열려 있어야 한다.
static func same_way(a: EnemyAttack, hero: Vector2, from: Vector2, sp: EnemySpawner = null) -> bool:
	var line := (hero - from).normalized()
	if line == Vector2.ZERO:
		return false
	if not a.contains(hero):
		var side := line.orthogonal() * 75.0
		return not a.contains(hero + side) or not a.contains(hero - side)
	var outs := {}
	var near := INF
	for i in 16:
		var u := Vector2.from_angle(TAU * i / 16.0)
		for k in range(1, 21):
			if not a.contains(hero + u * 25.0 * k):
				outs[u] = 25.0 * k
				near = minf(near, 25.0 * k)
				break
	var all := 0
	var good := 0
	var open := sp == null
	for u: Vector2 in outs:
		if float(outs[u]) <= near + 25.0:
			all += 1
			if absf(line.cross(u)) >= 0.7:
				good += 1
				open = open or open_at(sp, hero + u * float(outs[u]))
	return open and all > 0 and good * 2 >= all


static func _count(k: String) -> void:
	counts[k] = int(counts.get(k, 0)) + 1
