extends GdUnitTestSuite
## 방패 무리 (12-29 사용자 "방패병들도 전술이 안보여"): 뒤에 붙어 옴 → 세움 → 무너지면 흩어짐. 체력·피해·적 수·빠르기는 그대로.

const DT := 1.0 / 60.0
const SHIELDS := ["yodong_shieldman", "silla_shieldman", "fg_shieldman"]
const HERO := Vector2(0, 0)

var hero: Player
var sp: EnemySpawner
var now := 100.0


func before_test() -> void:
	hero = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	hero.add_child(h)
	add_child(hero)
	hero.set_physics_process(false)
	hero.health.max = 100000
	hero.health.current = 100000
	hero.global_position = HERO
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.target = hero
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	AttackTokens.clear()
	CommanderFormation.reset()
	now = 100.0
	EnemyAttack.clock = func() -> float: return now


func after_test() -> void:
	AttackTokens.clear()
	CommanderFormation.reset()
	BossSim.reset_globals()


func _put(id: String, at: Vector2, mode: int = 0) -> Enemy:
	var e: Enemy = sp.spawn_at(load("res://data/enemies/%s.tres" % id), at)
	e.global_position = at
	e.difficulty_mode = mode
	e.set_physics_process(false)
	return e


func _step(list: Array, secs: float) -> void:
	for i in int(secs / DT):
		now += DT
		for e: Enemy in list:
			if is_instance_valid(e) and not e.health.is_dead():
				e._physics_process(DT)


func _group(id: String = "yodong_shieldman", mode: int = 0) -> Array:
	var out: Array = [_put(id, Vector2(0, -480), mode)]
	for x: float in [-120.0, 0.0, 120.0]:
		out.append(_put("waegun_soldier", Vector2(x, -600), mode))
	return out


func test_soldiers_come_hidden_behind_the_shield() -> void:
	for id: String in SHIELDS:
		var g := _group(id, int(id == "silla_shieldman"))
		var hp: int = g[0].health.current
		_step(g, 0.5)
		assert_bool(ShieldMarch.bound(g[0])).override_failure_message(id).is_true()
		var b := ShieldMarch.band_of(g[0])
		assert_int(b.men.size()).is_between(2, 3)
		_step(g, 1.5)
		for o in b.men:  # 방패보다 멀리, 옆으로 벗어나지 않게
			assert_float(o.global_position.length()).is_greater(g[0].global_position.length() + 20.0)
			assert_float(absf(o.global_position.x - g[0].global_position.x)).is_less(90.0)
			assert_int(o.attack.state).is_equal(EnemyAttack.State.READY)
		assert_int(g[0].health.current).is_equal(hp)
		for e: Enemy in g:
			e.free()
		AttackTokens.clear()


func test_nobody_walks_faster_than_before() -> void:
	var g := _group()
	for i in 240:
		_step(g, DT * 1.01)
		for e: Enemy in g:
			assert_float((e.velocity - e.knockback).length()).is_less_equal(e.move_speed * e.speed_scale() + 1.0)


func test_it_plants_in_front_of_the_hero_then_lets_them_fight() -> void:
	var g := _group()
	var planted := false
	for i in 90:
		_step(g, 0.1)
		if ShieldMarch.holding(g[0], now) and not planted:
			planted = true
			assert_float(g[0].global_position.length()).is_between(180.0, 290.0)
			assert_bool(ShieldBlock.blocking(g[0])).is_true()
	assert_bool(planted).is_true()
	assert_bool(ShieldMarch.bound(g[1])).is_false()  # 멈춰 선 채 남지 않는다


func test_a_broken_shield_scatters_the_men() -> void:
	var g := _group()
	_step(g, 2.0)
	var men: Array = ShieldMarch.band_of(g[0]).men.duplicate()
	ShieldGrunt.drop(g[0], now, 2.0)
	_step(g, DT * 1.5)
	assert_bool(ShieldMarch.bound(g[0])).is_false()
	for o: Enemy in men:
		assert_bool(TroopFlinch.flinching(o)).is_true()
	_step(g, 4.0)
	assert_bool(ShieldMarch.bound(g[0])).is_false()  # 바로 다시 짓지 않는다


func test_going_round_the_shield_breaks_it() -> void:
	var g := _group()
	_step(g, 2.0)
	assert_bool(ShieldMarch.bound(g[0])).is_true()
	var men: Array = ShieldMarch.band_of(g[0]).men.duplicate()
	hero.global_position = g[0].global_position + Vector2(0, -200)
	_step(g, 0.5)
	assert_bool(ShieldGrunt.is_down(g[0], now)).is_true()
	assert_bool(TroopFlinch.flinching(men[0])).is_true()


func test_a_dead_shield_scatters_the_men() -> void:
	var g := _group()
	_step(g, 1.0)
	var men: Array = ShieldMarch.band_of(g[0]).men.duplicate()
	g[0].health.kill()
	assert_bool(ShieldMarch.bound(men[0])).is_false()
	assert_bool(TroopFlinch.flinching(men[0])).is_true()


func test_two_shields_walk_side_by_side_only_in_hell() -> void:
	for mode in [1, 2]:
		var g := _group("silla_shieldman", mode)
		g.append(_put("silla_shieldman", Vector2(170, -480), mode))
		_step(g, 0.6)
		assert_int(ShieldMarch.band_of(g[0]).shields.size()).is_equal(2 if mode == 2 else 1)
		if mode == 2:
			_step(g, 1.5)
			assert_float(absf(g[0].global_position.x - g[4].global_position.x)).is_between(60.0, 130.0)
		for e: Enemy in g:
			e.free()
		AttackTokens.clear()


## 대장전: 대장이 예고하는 동안 곁의 방패병이 제자리에 방패를 세운다. 무리는 짓지 않는다.
func test_it_guards_a_boss_who_is_winding_up() -> void:
	var boss := _put("yodong_murongxi", Vector2(0, -300))
	var s := _put("yodong_shieldman", Vector2(160, -260))
	CommanderFormation.lead = boss
	CommanderFormation.led = true
	ShieldMarch.tick(s, now)
	assert_bool(ShieldMarch.holding(s, now)).is_false()
	boss.attack.state = EnemyAttack.State.WINDUP
	boss.attack._timer = 1.0
	ShieldMarch.tick(s, now)
	assert_bool(ShieldMarch.holding(s, now)).is_true()
	assert_vector(ShieldMarch.velocity_of(s)).is_equal(Vector2.ZERO)
	assert_bool(ShieldMarch.bound(s)).is_false()


## 쏘는 줄의 활 둘셋도 방패 뒤로 붙고, 제 줄에는 그대로 남는다 (같은 순간에 쏜다). 풀리면 제자리로.
func test_archers_of_a_line_hide_too() -> void:
	var s := _put("yodong_shieldman", Vector2(0, -440))
	var f := FormationBrain.new(load("res://data/formations/yodong_bowman_arc.tres"), sp, Vector2(0, -560), Vector2.DOWN)
	sp.formations.append(f)
	var all: Array = [s]
	for i in f.data.count:
		var a := _put("yodong_bowman", f.slot_point(i))
		f.join(a, i)
		all.append(a)
	_step(all, 2.0)
	var b := ShieldMarch.band_of(s)
	assert_object(b).is_not_null()
	assert_int(b.men.size()).is_equal(3)
	for o in b.men:
		assert_object(o.formation).is_same(f)
		assert_float(absf(o.global_position.x - s.global_position.x)).is_less(80.0)
	ShieldGrunt.drop(s, now, 2.0)
	_step(all, 0.1)
	assert_bool(ShieldMarch.bound(all[1])).is_false()
	sp.formations.clear()


## 죽지 않고 치워진 졸병·방패병이 무리에 남지 않는다 (멀리 남은 적 치우기).
func test_removed_without_dying_leaves_the_group() -> void:
	var g := _group()
	_step(g, 1.0)
	var b := ShieldMarch.band_of(g[0])
	var man: Enemy = b.men[0]
	var n: int = b.men.size()
	g.erase(man)
	man.free()
	assert_int(b.men.size()).is_equal(n - 1)
	var left: Array = b.men.duplicate()
	_step(g, 0.1)
	var lead: Enemy = g.pop_front()
	lead.free()
	for o: Enemy in left:
		assert_bool(ShieldMarch.bound(o)).is_false()
	_step(g, 0.2)


## 영웅이 멀리 떠나면 바로 풀린다 (방패를 세운 채 남지도 않는다).
func test_it_lets_go_when_the_hero_runs_away() -> void:
	var g := _group()
	for i in 60:
		if ShieldMarch.holding(g[0], now):
			break
		_step(g, 0.1)
	assert_bool(ShieldMarch.holding(g[0], now)).is_true()
	hero.global_position = Vector2(0, 1500)
	_step(g, DT * 1.5)
	for e: Enemy in g:
		assert_bool(ShieldMarch.bound(e)).is_false()
	assert_bool(ShieldMarch.holding(g[0], now)).is_false()


## 지옥의 두 방패: 앞 방패가 기절하면 남은 방패가 무리를 잇는다.
func test_the_mate_takes_over_from_a_stunned_lead() -> void:
	var g := _group("silla_shieldman", 2)
	g.append(_put("silla_shieldman", Vector2(170, -480), 2))
	_step(g, 0.6)
	var b := ShieldMarch.band_of(g[0])
	var mate: Enemy = b.shields[1]
	b.shields[0].stun(3.0)
	_step(g, 0.5)
	assert_int(b.shields.size()).is_equal(1)
	assert_object(b.shields[0]).is_same(mate)
	assert_bool(ShieldMarch.bound(g[0])).is_false()
	assert_bool(ShieldMarch.bound(b.men[0])).is_true()


## 모두 같이 멎었다 깨면 (큰 예고의 얼음) 누가 먼저 움직이든 무리는 그대로다.
func test_everybody_frozen_together_keeps_the_group() -> void:
	var g := _group("silla_shieldman", 2)
	g.append(_put("silla_shieldman", Vector2(170, -480), 2))
	_step(g, 0.6)
	var b := ShieldMarch.band_of(g[0])
	assert_int(b.shields.size()).is_equal(2)
	now += 1.5
	g.reverse()
	_step(g, 0.1)
	assert_int(b.shields.size()).is_equal(2)
	assert_bool(ShieldMarch.bound(b.men[0])).is_true()


## 신라 보통은 무리를 짓지 않고 모습만: 멈춰 서면 세우고 걸으면 든다. 어려움과 다른 전장은 그대로 무리를 짓는다.
func test_easy_silla_keeps_only_the_look() -> void:
	for c: Array in [["silla_shieldman", 0, false], ["silla_shieldman", 1, true], ["yodong_shieldman", 0, true]]:
		var g := _group(c[0], c[1])
		_step(g, 0.5)
		assert_bool(ShieldMarch.bound(g[0])).override_failure_message(str(c)).is_equal(c[2])
		for e: Enemy in g:
			e.free()
		AttackTokens.clear()
	var s := _put("silla_shieldman", Vector2(0, -200), 0)
	var still := func(secs: float, v: Vector2) -> void:
		for i in ceili(secs / DT):
			now += DT
			s.velocity = v
			ShieldMarch.tick(s, now)
	still.call(0.3, Vector2(0, 90))
	assert_bool(ShieldMarch.holding(s, now)).is_false()
	still.call(DT, Vector2.ZERO)  # 막 멈춘 한 틱으로는 세우지 않는다 (치고 나서 바로 걷는 때)
	assert_bool(ShieldMarch.holding(s, now)).is_false()
	now += 1.0  # 기절에서 깬 첫 틱도
	still.call(DT, Vector2.ZERO)
	assert_bool(ShieldMarch.holding(s, now)).is_false()
	still.call(0.3, Vector2.ZERO)
	assert_bool(ShieldMarch.holding(s, now)).is_true()
	assert_vector(ShieldMarch.velocity_of(s)).is_equal(Vector2.INF)
	still.call(DT, Vector2(0, 90))
	assert_bool(ShieldMarch.holding(s, now)).is_false()
	still.call(0.3, Vector2.ZERO)  # 바로 다시 세우지는 않는다
	assert_bool(ShieldMarch.holding(s, now)).is_false()
