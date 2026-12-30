extends GdUnitTestSuite
## 방패 벽은 활병 앞을 막는다 (12-30 사용자 "뒤에 원거리를 막아줘야지"): 같은 쪽에 나와 뒤에 두 줄로 숨기고, 두고 가지 않는다.

const DT := 1.0 / 60.0
const ID := "yodong_shieldman"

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
	await get_tree().process_frame  # 지우기로 한 살·예고가 다 치워진 뒤에 센다


func _put(id: String, at: Vector2) -> Enemy:
	var e: Enemy = sp.spawn_at(load("res://data/enemies/%s.tres" % id), at)
	e.global_position = at
	e.set_physics_process(false)
	return e


## 물리 틀 안에서 굴린다: 밖이면 move_and_slide가 그리는 틀의 시간으로 걸어 한 걸음이 몇 배가 된다.
func _tree_step(secs: float) -> void:
	if not Engine.is_in_physics_frame():
		await get_tree().physics_frame
	for i in int(secs / DT):
		now += DT
		for e in sp.get_children():
			if e is Enemy and not (e as Enemy).health.is_dead():
				(e as Enemy)._physics_process(DT)
		FormationSpawn.tick_all(sp, DT)


func _band() -> ShieldBand:
	for b: ShieldBand in ShieldBand.of.values():
		if b.wall:
			return b
	return null


func _row(n: int = 4, y: float = -320.0) -> void:
	for i in n:
		_put(ID, Vector2((i - (n - 1) * 0.5) * 71.0, y))


## 활 줄 하나: 예고 없이 바로 세운다.
func _line(at: Vector2) -> FormationBrain:
	var d := load("res://data/formations/yodong_bowman_arc.tres") as FormationData
	var f := FormationBrain.new(d, sp, at, at.direction_to(hero.global_position))
	sp.formations.append(f)
	for i in d.count:
		var e := _put("yodong_bowman", f.slot_point(i))
		f.join(e, i)
	return f


func _behind(b: ShieldBand, f: FormationBrain) -> int:
	return f.alive().filter(func(e: Enemy) -> bool:
		var off := e.global_position - b.at
		return off.dot(b.front) < -20.0 and absf(off.dot(b.front.orthogonal())) < b.gap * 2.5).size()


## 활 대형은 방금 나온 방패 줄의 바로 뒤, 영웅 반대쪽에 두 줄로 나온다.
func test_the_line_rises_behind_the_shields() -> void:
	var d := load("res://data/formations/yodong_bowman_arc.tres") as FormationData
	assert_bool(ShieldScreen.fits(d)).is_true()
	var shield := load("res://data/enemies/%s.tres" % ID) as EnemyData
	for i in 4:
		ShieldRow.place(sp, shield, Vector2(20, -300), Vector2.ZERO)
	var wall := ShieldScreen.behind(sp, d)
	assert_int(wall.size()).is_equal(5)
	assert_float((wall[1] as Vector2).y).is_equal(1.0)
	for i in 8:
		assert_float(ShieldScreen.spot(wall[0], wall[1], wall[2], wall[3], wall[4], i).y).is_less((wall[0] as Vector2).y - 50.0)
	assert_array(ShieldScreen.behind(sp, d)).is_empty()  # 한 줄에 한 번


## 반원으로 흩어진 활병이 벽 뒤로 모이고, 벽은 그 앞에서 멈춰 기다린다.
func test_the_arc_gathers_behind_the_wall_and_the_wall_stays() -> void:
	_row()
	var f := _line(Vector2(0, -400))
	await _tree_step(8.0)
	var b := _band()
	assert_object(b.host).is_same(f)
	assert_int(_behind(b, f)).is_equal(8)
	for i in b.men.size():  # 저마다 제자리에 닿는다 (서로 걸려 굳지 않음). 겨누며 물러나는 몫(73px)까지
		assert_float(b.men[i].global_position.distance_to(ShieldMarch.spot_of(b, i))).is_less(80.0)
	assert_float(b.at.distance_to(hero.global_position)).is_between(ShieldMarch.DATA.screen_dist - 12.0, ShieldMarch.DATA.screen_dist + 60.0)
	await _tree_step(6.0)
	assert_float(b.at.distance_to(hero.global_position)).is_greater(ShieldMarch.DATA.screen_dist - 12.0)
	assert_int(_behind(b, f)).is_equal(8)


## 활 대형이 건너편에 있으면 벽이 그쪽으로 돌아가 앞을 막는다.
func test_the_wall_goes_round_to_the_archers() -> void:
	_row()
	_line(Vector2(0, 400))
	await _tree_step(12.0)
	var b := _band()
	assert_float(b.front.y).is_less(0.0)
	assert_float(b.at.y).is_greater(0.0)
	assert_int(_behind(b, b.host)).is_greater_equal(6)


## 앞에서 친 평타는 방패에 막혀 활병에게 안 닿고, 옆에서 치거나 앞의 방패가 없으면 닿는다.
func test_a_basic_swing_does_not_reach_through_the_wall() -> void:
	_row()
	_line(Vector2(0, -400))
	await _tree_step(8.0)
	var b := _band()
	var m := b.men[0]
	var front := m.global_position + b.front * 160.0
	assert_bool(ShieldScreen.covers(m, front)).is_true()
	assert_bool(ShieldScreen.covers(m, m.global_position - b.front * 60.0)).is_false()
	assert_bool(ShieldScreen.covers(b.shields[0], front)).is_false()
	b.shields.assign(b.shields.filter(func(s: Enemy) -> bool: return absf(s.global_position.x - m.global_position.x) > b.gap * 0.6))
	assert_bool(ShieldScreen.covers(m, front)).is_false()


## 벽이 다 무너지면 줄은 제 모양으로 돌아가고, 활병이 다 쓰러지면 벽은 다시 영웅에게 다가온다.
func test_the_two_let_go_of_each_other() -> void:
	_row()
	var f := _line(Vector2(0, -400))
	await _tree_step(8.0)
	var b := _band()
	for m in f.alive():
		(m as Enemy).health.kill()
	await _tree_step(10.0)
	assert_object(b.host).is_null()
	assert_float(b.at.distance_to(hero.global_position)).is_less(170.0)
	await _tree_step(0.1)
	var g := _line(Vector2(0, -400))
	await _tree_step(2.0)
	assert_object(b.host).is_same(g)
	for s in b.shields.duplicate():
		s.health.kill()
	assert_object(ShieldScreen.of_line(g)).is_null()
	assert_bool(g.alive().any(func(e: Enemy) -> bool: return ShieldBand.bound(e))).is_false()


## 영웅이 활병 뒤로 돌아가 있으면 벽도 반대쪽으로 넘어가 다시 그 앞을 막는다.
func test_the_wall_crosses_over_when_the_hero_stays_behind() -> void:
	_row()
	_line(Vector2(0, -400))
	await _tree_step(8.0)
	var b := _band()
	hero.global_position = b.at + Vector2(0, -700)
	await _tree_step(9.0)
	assert_float(b.front.y).is_less(0.0)
	assert_int(_behind(b, b.host)).is_greater_equal(6)


## 영웅이 밀고 들어와도 벽은 영웅을 쫓지 않고, 떨어지면 도로 제 거리로 물러난다. 활병은 예전 거리(380)쯤.
func test_the_wall_gives_ground_instead_of_pushing() -> void:
	_row()
	var f := _line(Vector2(0, -400))
	await _tree_step(8.0)
	var b := _band()
	hero.global_position = b.at + b.front * 170.0
	await _tree_step(9.0)
	assert_float(b.at.distance_to(hero.global_position)).is_greater(230.0)
	var sum := 0.0
	for e: Enemy in f.alive():
		sum += e.global_position.distance_to(hero.global_position)
	assert_float(sum / f.alive().size()).is_between(320.0, 430.0)


## 방패가 반 무너지면 활병이 겨눔을 놓치고 양옆으로 갈라진다. 바로 다시 숨지 않는다.
func test_a_broken_wall_splits_the_archers() -> void:
	_row()
	var f := _line(Vector2(0, -400))
	await _tree_step(8.0)
	var b := _band()
	var wide := func() -> float:
		var xs := f.alive().map(func(e: Enemy) -> float: return e.global_position.x)
		return float(xs.max()) - float(xs.min())
	var was: float = wide.call()
	b.shields[0].health.kill()
	await _tree_step(0.3)
	assert_object(b.host).is_same(f)
	b.shields[0].health.kill()
	await _tree_step(0.1)
	assert_object(b.host).is_null()
	assert_bool(f.is_aiming()).is_false()
	await _tree_step(1.2)
	assert_float(wide.call()).is_greater(was + 120.0)
	assert_object(ShieldScreen.of_line(f)).is_null()


## 영웅을 둘러싼 원 (4군): 벽 쪽 활병만 벽 뒤로 가고 나머지는 제자리.
func test_only_the_near_side_of_a_ring_goes_behind() -> void:
	_row(4, -265.0)
	var d := load("res://data/formations/four_garrisons_hunt_ring.tres") as FormationData
	var f := FormationBrain.new(d, sp, Vector2.ZERO, Vector2.DOWN)
	sp.formations.append(f)
	for i in d.count:
		f.join(_put(String(d.member.id), f.slot_point(i)), i)
	await _tree_step(6.0)
	var b := _band()
	assert_object(b.host).is_same(f)
	assert_int(b.men.size()).is_equal(3)
	assert_int(_behind(b, f)).is_equal(3)
	assert_float(b.at.distance_to(hero.global_position)).is_between(190.0, 260.0)
	var below := f.alive().filter(func(e: Enemy) -> bool: return e.global_position.y > 100.0)
	assert_int(below.size()).is_equal(3)


## 진짜 평타: 벽 앞에서 친 광개토 3타는 활병을 끌지도 맞히지도 못한다. 방패가 없으면 맞는다.
func test_a_real_swing_and_its_pull_stop_at_the_wall() -> void:
	_row()
	var f := _line(Vector2(0, -400))
	await _tree_step(8.0)
	var b := _band()
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/gwanggaeto.tres")
	add_child(p)
	p.set_physics_process(false)
	p.global_position = b.at + b.front * 70.0
	var atk := AutoAttack.new()
	atk.name = "AutoAttack"
	atk.player = p
	atk.data = p.hero.attack
	p.add_child(atk)
	atk.set_physics_process(false)
	atk.chain_step = 3
	atk._swing_dir = -b.front
	var hurt := func(e: Enemy) -> bool: return e.health.current < e.health.max
	MeleePull.on_windup(atk, p.global_position, -b.front, f.alive(), 0.4)
	assert_bool(f.alive().any(func(e: Enemy) -> bool: return e.launch.active())).is_false()
	b.men.clear()  # 띄워져 무리에서 잠깐 빠진 때에도 막힌다
	MeleeStrike.strike(atk, p.global_position, f.alive())
	assert_bool(f.alive().any(hurt)).is_false()
	b.shields.clear()
	MeleeStrike.strike(atk, p.global_position, f.alive())
	assert_bool(f.members.any(hurt)).is_true()
	BladeBite.reset()
	GameTime.reset_all()


## 뒤 활병의 살은 제 앞 방패를 지나가고, 벽 밖의 적은 예전대로 맞힌다.
func test_arrows_pass_their_own_shields() -> void:
	_row()
	_line(Vector2(0, -400))
	await _tree_step(8.0)
	var b := _band()
	var d := FriendlyFireData.new()
	var s := b.shields[0]
	assert_object(FriendlyFire.touching(s.global_position, 14.0, b.men[0], d, [s])).is_null()
	assert_object(FriendlyFire.touching(s.global_position, 14.0, null, d, [s])).is_same(s)


## 영웅이 활병 사이에 들어와 있으면 벽은 왔다 갔다 하지 않는다.
func test_the_wall_does_not_shuttle_when_the_hero_is_among_the_archers() -> void:
	_row()
	_line(Vector2(0, -400))
	await _tree_step(8.0)
	var b := _band()
	hero.global_position = b.at - b.front * 100.0
	var turns := 0
	var was := b.front.y
	for i in 60:
		await _tree_step(0.1)
		turns += int(signf(b.front.y) != signf(was))
		was = b.front.y
	assert_int(turns).is_less_equal(1)


## 막 뚫린 줄은 새 방패병이 와도 쉬는 동안 다시 숨지 않는다.
func test_new_shields_do_not_take_the_broken_line_back() -> void:
	_row()
	var f := _line(Vector2(0, -400))
	await _tree_step(8.0)
	for s in _band().shields.duplicate():
		s.health.kill()
	_row(2, -300.0)
	await _tree_step(3.0)
	assert_bool(f.alive().any(func(e: Enemy) -> bool: return ShieldBand.bound(e))).is_false()


## 쏘는 박자는 제 거리로 잰다: 벽 뒤에 있어도 영웅이 멀면 아직 온 것이 아니다.
func test_the_beat_waits_for_the_old_range() -> void:
	_row()
	var f := _line(Vector2(0, -400))
	await _tree_step(8.0)
	f.cycle.phase = FormationCycle.Phase.MOVE
	assert_bool(FormationMove.anchor(f, DT, hero)).is_true()
	hero.global_position += _band().front * 200.0
	assert_bool(FormationMove.anchor(f, DT, hero)).is_false()


## 무너지는 사이 새 방패가 와도 둘째가 무너지면 갈라진다 (신라 돌기: 끝없이 이어 붙어 한 덩어리로 남던 것).
func test_new_shields_do_not_undo_the_break() -> void:
	_row()
	var f := _line(Vector2(0, -400))
	await _tree_step(8.0)
	var b := _band()
	b.shields[0].health.kill()
	await _tree_step(0.1)
	assert_bool(ShieldWall.join(_put(ID, b.at + Vector2(110, 0)), hero.global_position)).is_true()
	assert_int(b.shields.size()).is_equal(4)
	assert_object(b.host).is_same(f)
	b.shields[0].health.kill()
	await _tree_step(0.1)
	assert_object(b.host).is_null()


## 활 앞의 벽인 동안만 머리 위 막힘 방패를 숨긴다 (뒤 활병에게 겹친다). 벽이 풀리거나 혼자면 그대로 보인다.
func test_the_guard_icon_hides_only_in_front_of_archers() -> void:
	_row()
	_line(Vector2(0, -400))
	await _tree_step(8.0)
	var b := _band()
	var s := b.shields[0]
	var g := GuardIcon.new()
	g._e = s
	g.texture = GuardIconData.get_default().texture
	s.add_child(g)
	var run := func() -> void:
		for i in 30:
			g._ms = Time.get_ticks_msec() - 100
			g._process(0.1)
	g._a = 1.0
	g._pulse = 9.0
	run.call()
	assert_bool(ShieldScreen.fronts(s)).is_true()
	assert_bool(ShieldScreen.fronts(b.men[0])).is_false()
	assert_bool(g.visible).is_false()
	b.host = null
	g._pulse = 9.0
	run.call()
	assert_bool(g.visible).is_true()
