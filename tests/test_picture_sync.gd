extends GdUnitTestSuite
## 움직이는 그림이 몸에 닿을 때 맞는다 (38): 대장 돌진·달려가는 물결 (BossRun), 띠를 지나가는 물마루·언 금·말발굽 (LateBand).
## 예전에 안 맞던 때는 지금도 안 맞는다. 표(LATE| 줄)는 적 자료 전체를 같은 잣대로 훑은 것: 고치기 전 → 뒤 (초).

const DT := 1.0 / 60.0
const SHIMAZU := "res://data/enemies/noryang_shimazu.tres"
const DECK := "res://data/enemies/myeongnyang_kurushima.tres"
const TIDE := "res://data/enemies/ny_flagship_captain.tres"
const STEP := 0.035  # 한두 틀

var hero: Player
var sp: EnemySpawner


func before_test() -> void:
	hero = _new_hero()
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.target = hero
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func _new_hero() -> Player:
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	p.health.max = 100000
	p.health.current = 100000
	return p


func after_test() -> void:
	if is_instance_valid(hero):
		hero.free()
	EnemyAttack.active_windups = 0


func _hp() -> int:
	return hero.health.current


func _moving(d: EnemyAttackData) -> bool:
	return d.damage > 0 and d.length > 1.0 and (d.kind == EnemyAttackData.Kind.CHARGE or BossRun.sweeps(d))


func _longest(data: EnemyData, sweep: bool = false) -> EnemyAttackData:
	var best: EnemyAttackData = null
	for d in ChargeWalk.attacks(data):
		if _moving(d) and BossRun.sweeps(d) == sweep and (best == null or d.length > best.length):
			best = d
	return best


## at에 선 영웅에게 d의 예고를 막 다 채운 적.
func _ready_to_strike(data: EnemyData, d: EnemyAttackData, at: Vector2) -> Enemy:
	hero.global_position = at
	var e: Enemy = sp.spawn_at(data, Vector2.ZERO)
	e.set_physics_process(false)
	e.global_position = Vector2.ZERO
	var a := e.attack
	a.data = d
	a.shot_gate = Callable()
	a.start_check = Callable()
	a.hold_left = 0.0
	a.state = EnemyAttack.State.READY
	assert_bool(a.begin_windup(Vector2.ZERO, hero)).is_true()
	a._timer = DT * 0.5
	a.late_hold = 0.0
	return e


## 예고 끝부터 영웅이 맞기까지 초 (안 맞으면 -1).
func _time_to_hit(e: Enemy) -> float:
	var full := _hp()
	for n in 60:
		e._physics_process(DT)
		if _hp() < full:
			return n * DT
	return -1.0


func test_reach_time_follows_the_easing_body() -> void:
	assert_float(BossRun.reach_time(-5.0, 500.0, 0.4)).is_equal(0.0)
	assert_float(BossRun.reach_time(500.0, 500.0, 0.4)).is_equal_approx(0.4, 0.001)
	assert_float(BossRun.reach_time(375.0, 500.0, 0.4)).is_equal_approx(0.2, 0.001)
	assert_float(BossRun.reach_time(501.0, 500.0, 0.4)).is_equal(INF)


## 적 자료의 모든 대장 돌진·물결: 띠 먼 끝에 선 영웅이 그림이 닿을 때 맞는다.
func test_every_boss_run_hits_when_the_picture_arrives() -> void:
	var done := {}
	var late := 0
	for b: Array in ChargeWalk.bosses():
		for d in ChargeWalk.attacks(b[1]):
			var key := "%s|%s|%s" % [b[0], d.move_name if d.move_name != "" else d.resource_name, d.length]
			if not _moving(d) or done.has(key):
				continue
			done[key] = true
			hero.free()  # 앞 공격의 무적·밀려남이 남지 않게 새 영웅
			hero = _new_hero()
			sp.target = hero
			var e := _ready_to_strike(b[1], d, Vector2(0, d.length - 8.0))
			var was := BossRun.late(e, e.attack, hero)
			var got := _time_to_hit(e)
			if got < 0.0:
				print("LATE|none|", key)
			else:
				var now := was - got
				print("LATE|%s|%.2f|%.2f" % [key, was, now])
				assert_float(now).override_failure_message("%s %s" % [key, now]).is_less_equal(BossRun.LATE + 0.005).is_greater_equal(-STEP)
				late += int(was > BossRun.LATE)
			e.free()
			EnemyAttack.active_windups = 0
	assert_int(late).is_greater(5)


func test_stepping_out_or_dashing_before_the_body_comes_is_safe() -> void:
	var data := load(SHIMAZU) as EnemyData
	var d := _longest(data)
	var at := Vector2(0, d.length - 20.0)
	var full := _hp()
	var e := _ready_to_strike(data, d, at)
	e._physics_process(DT)
	assert_object(e.charge_run).is_not_null()
	assert_bool(ChargeRun.running(e)).is_true()  # 붉은 띠는 몸이 올 때까지 남는다
	hero.global_position = at + Vector2(d.width, 0)
	assert_float(_time_to_hit(e)).is_equal(-1.0)
	assert_object(e.charge_run).is_null()
	assert_int(e.attack.strikes).is_equal(1)
	assert_int(_hp()).is_equal(full)
	e.free()
	e = _ready_to_strike(data, d, at)
	e._physics_process(DT)
	hero.request_dash(Vector2.RIGHT)
	assert_float(_time_to_hit(e)).is_equal(-1.0)
	assert_int(e.attack.strikes).is_equal(1)


## 벽에 막혀 몸이 못 간 앞쪽에 서 있으면 몸이 설 때 맞는다 (붉은 띠 안인데 안 맞지 않게).
func test_a_blocked_charge_still_hits_the_rest_of_its_lane() -> void:
	var data := load(SHIMAZU) as EnemyData
	var d := _longest(data)
	sp.blocked_check = func(p: Vector2, _r: float) -> bool: return p.y > d.length * 0.4
	var e := _ready_to_strike(data, d, Vector2(0, d.length - 20.0))
	assert_float(_time_to_hit(e)).is_between(d.charge_time - 0.001, d.charge_time + STEP)


## 예고 끝에 무적이던 영웅은 예전처럼 안 맞는다 — 몸이 오는 사이 무적이 풀려도.
func test_a_hero_safe_at_the_old_moment_stays_safe() -> void:
	var data := load(SHIMAZU) as EnemyData
	var d := _longest(data)
	var e := _ready_to_strike(data, d, Vector2(0, d.length - 20.0))
	var full := _hp()
	hero.grant_invulnerability(0.05)
	assert_bool(hero.is_invulnerable()).is_true()
	e._physics_process(DT)
	assert_object(e.charge_run).is_null()
	hero._skill_invuln = 0.0
	for i in 40:
		e._physics_process(DT)
	assert_int(_hp()).is_equal(full)


## 답 못 한 필살의 돌진: 몸이 닿을 때 반드시 맞고, 그 사이 다른 것은 안 얹힌다. 그 사이 찬 무력화는 맞은 뒤에 열린다.
func test_the_sure_blow_lands_with_the_body_and_a_break_waits() -> void:
	var data := load(SHIMAZU) as EnemyData
	var d := _longest(data)
	var e := _ready_to_strike(data, d, Vector2(0, d.length - 20.0))
	e.attack.set_meta(BossPilsalAnswer.ATTACK_MUST, e.get_instance_id())
	var due := BossRun.late(e, e.attack, hero)
	var full := _hp()
	e._physics_process(DT)
	assert_object(e.charge_run).is_not_null()
	assert_bool(hero.is_invulnerable()).is_true()
	assert_bool(SwingThrough.defers(e)).is_true()
	var opened := [0]
	SwingThrough.later(e, &"break", func() -> void: opened[0] += 1)
	SwingThrough.tick(e)
	assert_int(opened[0]).is_equal(0)
	var got := _time_to_hit(e) + DT
	assert_float(got).is_between(due - 0.001, due + STEP)
	assert_int(_hp()).is_less(full)
	assert_bool(SwingThrough.defers(e)).is_false()
	SwingThrough.tick(e)
	assert_int(opened[0]).is_equal(1)


## 달려가는 파도: 바닥은 한 번만 깔리고 물마루가 닿을 때 맞는다.
func test_the_deck_wave_lays_one_floor_and_hits_on_arrival() -> void:
	var data := load(DECK) as EnemyData
	var d := _longest(data, true)
	assert_object(d).is_not_null()
	var e := _ready_to_strike(data, d, Vector2(0, 700))
	var due := BossRun.late(e, e.attack, hero)
	var got := _time_to_hit(e)
	assert_float(got).is_between(due - 0.001, due + STEP)
	assert_int(sp.get_children().filter(func(c: Node) -> bool: return c is WetDeck).size()).is_equal(1)


func _band(source: Enemy, d: BossMarkData, at: Vector2, long: float) -> BossMark:
	var m := BossMark.new()
	m.data = d
	m.source = source
	m.player = hero
	m.damage = 20
	m.dir = Vector2.RIGHT
	m.length = long
	sp.add_child(m)
	m.global_position = at
	return m


func _late_bands() -> Array:
	return sp.get_children().filter(func(c: Node) -> bool: return c is LateBand and not c.is_queued_for_deletion())


## 띠를 터뜨리고 영웅이 맞기까지 초 (안 맞으면 -1).
func _blow(m: BossMark, act: Callable = Callable()) -> float:
	var full := _hp()
	m._strike()
	m.queue_free()
	for n in 40:
		if _hp() < full:
			return n * DT
		if act.is_valid():
			act.call(n)
		for b: LateBand in _late_bands():
			b._physics_process(DT)
	return -1.0


func _tide(data: EnemyData) -> BossMarkData:
	for d in ChargeWalk.attacks(data):
		if d.marks and d.marks.hit and d.marks.hit.surge:
			return d.marks
	return null


func test_the_tide_band_hits_when_the_crest_arrives() -> void:
	var data := load(TIDE) as EnemyData
	var d := _tide(data)
	assert_object(d).is_not_null()
	var e: Enemy = sp.spawn_at(data, Vector2.ZERO)
	e.set_physics_process(false)
	var half := d.band_width * 0.5
	hero.global_position = Vector2(0, 300 - half + 4)  # 물이 들어오는 쪽: 터지는 순간
	assert_float(_blow(_band(e, d, Vector2(0, 300), 800))).is_equal(0.0)
	hero._hurt_cd = 0.0
	hero.global_position = Vector2(0, 300 + half - 4)  # 나가는 쪽: 물마루가 올 때
	var m := _band(e, d, Vector2(0, 300), 800)
	var due := BandFront.of(m).lag(hero.global_position, hero.body_radius)
	assert_float(due).is_greater(BandFront.LATE)
	assert_float(_blow(m)).is_between(due - 0.001, due + STEP)
	hero._hurt_cd = 0.0
	var out := func(n: int) -> void:
		if n == 1:
			hero.global_position.y += half  # 물마루 앞에서 걸어 나감
	assert_float(_blow(_band(e, d, Vector2(0, 300), 800), out)).is_equal(-1.0)
	assert_int(_late_bands().size()).is_equal(0)


## 표시를 쓰는 모든 적의 띠: 그림이 LATE초 넘게 늦는 자리는 모두 기다렸다 맞는다.
func test_every_band_waits_for_its_moving_picture() -> void:
	var done := {}
	for b: Array in ChargeWalk.all():
		var data := b[1] as EnemyData
		var marks := {}
		for a in ChargeWalk.attacks(data):
			var d := a.marks if a.marks else BossMark.flanks_for(data.boss_feel, a)
			if d and d.shape == BossMarkData.Shape.BAND and not d.roll:
				marks[d] = maxf(a.length * (d.flank_to - d.flank_from), 300.0) if d.place == BossMarkData.Place.FLANKS else d.band_length
		if marks.is_empty():
			continue
		var e: Enemy = sp.spawn_at(data, Vector2.ZERO)
		e.set_physics_process(false)
		for d: BossMarkData in marks:
			var m := _band(e, d, Vector2(0, 400), marks[d])
			var f := BandFront.of(m)
			if f == null:
				m.free()
				continue
			var far := f.axis * (f.span * 0.5 - 4.0)
			hero.global_position = m.global_position + far
			hero._hurt_cd = 0.0
			hero.health.current = 100000
			var was := f.lag(hero.global_position, hero.body_radius)
			var got := _blow(m)
			print("LATE|%s|띠 %s|%.2f|%.2f" % [b[0], BandFront.Way.keys()[f.way], was, was - got])
			assert_float(got).is_greater_equal(0.0)
			assert_float(was - got).override_failure_message(str(b[0])).is_less_equal(BandFront.LATE + 0.005)
		e.free()


## 피한 돌진도 몸이 설 때 터짐을 그린다 (기록이 먼저 놓여 사라지던 것).
func test_a_dodged_charge_still_bursts_where_the_body_stops() -> void:
	var data := load(SHIMAZU) as EnemyData
	var d := _longest(data)
	var at := Vector2(0, d.length - 20.0)
	var e := _ready_to_strike(data, d, at)
	e._physics_process(DT)
	var plan := {"pos": Vector2.ZERO}
	var drawn := [0]
	(e.charge_run as BossRun).blast = [func() -> void: drawn[0] += 1, plan]
	hero.global_position = at + Vector2(d.width * 2.0, 0)
	assert_float(_time_to_hit(e)).is_equal(-1.0)
	assert_object(e.charge_run).is_null()
	for i in 120:
		if drawn[0] > 0:
			break
		await get_tree().physics_frame
	assert_int(drawn[0]).is_equal(1)
	assert_float((plan["pos"] as Vector2).y).is_greater(d.length * 0.5)
