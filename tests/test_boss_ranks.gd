extends GdUnitTestSuite
## 대장전 대형 (사용자 12-29): BossRanks — 그려진 몸 크기로 정한 자리, 역할, 물러날 길.

const ENEMY := preload("res://scenes/enemy.tscn")
const HALF := Vector2(330, 587)

var _now := 0.0


func before_test() -> void:
	_now = 100.0
	EnemyAttack.clock = func() -> float: return _now
	CommanderMoves.reset()


func after_test() -> void:
	EnemyAttack.clock = Callable()
	CommanderSpacing.override = null
	CommanderMoves.reset()


func _all_open(_q: Vector2) -> bool:
	return true


func _foe(id: String, at: Vector2, hero: Node2D, root: Node2D) -> Enemy:
	var e := ENEMY.instantiate() as Enemy
	e.data = load("res://data/enemies/%s.tres" % id) as EnemyData
	e.target = hero
	e.ai_seed = root.get_child_count()
	e.position = at
	root.add_child(e)
	e.set_physics_process(false)
	return e


func _world() -> Array:
	var root: Node2D = auto_free(Node2D.new())
	add_child(root)
	var p := Player.new()
	root.add_child(p)
	p.set_physics_process(false)
	return [root, p]


## 어느 대장 크기·어느 쪽에서도 넷까지 서로도 대장과도 그려진 몸이 25% 넘게 덮이지 않고, 등 뒤는 빈다.
func test_places_never_cover_each_other() -> void:
	var d := CommanderSpacing.data()
	for body: Vector3 in [Vector3(126, 299, 68), Vector3(150, 342, 88), Vector3(268, 314, 58)]:
		for i in 8:
			var boss := Vector2.from_angle(TAU * i / 8.0) * 210.0
			for n in range(1, 5):
				var asks: Array = []
				for k in n:
					asks.append([Vector3(90, 205, 40), -1.0 if k % 2 == 0 else 1.0, 0.0, 200.0])
				var out := DrawnApart.places(boss, boss.normalized(), body, asks, HALF, d, _all_open)
				var at: Array[Rect2] = [_box(boss, body)]
				for q in out:
					if q == Vector2.INF:
						assert_int(n).override_failure_message("%s %d번째 쪽, %d마리에서 자리 없음" % [body, i, n]).is_greater(2)
						continue
					assert_float(absf(q.x)).is_less_equal(270.01)
					var r := _box(q, Vector3(90, 205, 40))
					for o in at:
						assert_float(r.intersection(o).get_area() / minf(r.get_area(), o.get_area())).override_failure_message("%s %d %d" % [body, i, n]).is_less_equal(0.25)
					at.append(r)


## 큰 대장일수록 옆이 더 벌어진다.
func test_bigger_boss_opens_the_sides() -> void:
	var d := CommanderSpacing.data()
	var ask := [[Vector3(90, 205, 40), 1.0, 0.0, 200.0]]
	var small := DrawnApart.places(Vector2(0, -210), Vector2.UP, Vector3(120, 280, 60), ask, HALF, d, _all_open)[0]
	var big := DrawnApart.places(Vector2(0, -210), Vector2.UP, Vector3(268, 314, 58), ask, HALF, d, _all_open)[0]
	assert_float(big.x).is_greater(small.x + 30.0)


## 양옆 수는 하나까지만 다르다.
func test_sides_are_balanced() -> void:
	assert_int(BossRanks.left_count([0.1, 0.2, 0.3, 0.4])).is_equal(2)
	assert_int(BossRanks.left_count([-0.4, -0.2, 0.3])).is_equal(2)
	assert_int(BossRanks.left_count([0.3])).is_equal(0)
	assert_int(BossRanks.left_count([-0.3])).is_equal(1)
	assert_int(BossRanks.left_count([])).is_equal(0)


## 막힌 쪽(벽)에는 자리를 잡지 않는다.
func test_walls_send_them_to_the_other_side() -> void:
	var out := DrawnApart.places(Vector2(0, -210), Vector2.UP, Vector3(126, 299, 68), [[Vector3(90, 205, 40), 1.0, 0.0, 200.0]], HALF, CommanderSpacing.data(),
		func(q: Vector2) -> bool: return q.x < 40.0)
	assert_float(out[0].x).is_less(0.0)


## 진짜 적: 대장·정예·중장·활잡이가 한데 뭉쳐 있어도 걸어서 갈라 선다. 무사·중장도 자리를 받는다. 대장이 없거나 끄면 예전 그대로.
func test_boss_fight_gives_everyone_a_place() -> void:
	var w := _world()
	var p: Player = w[1]
	var boss := _foe("waegun_commander", Vector2(0, -230), p, w[0])
	var foes: Array[Enemy] = [_foe("waegun_elite", Vector2(10, -220), p, w[0]), _foe("waegun_heavy", Vector2(-10, -225), p, w[0]), _foe("waegun_gunner_captain", Vector2(5, -240), p, w[0])]
	for i in 420:
		_now += 1.0 / 60.0
		for e in foes:
			assert_bool(CommanderFormation.has_slot(e, p)).is_true()
			var v := CommanderFormation.part(e, CommanderFormation.walk(e, p, 130.0), p, 130.0)
			e.global_position += v / 60.0
	var all: Array[Enemy] = [boss]
	all.append_array(foes)
	for i in all.size():
		for j in range(i + 1, all.size()):
			var a := _rect(all[i])
			var b := _rect(all[j])
			assert_float(a.intersection(b).get_area() / minf(a.get_area(), b.get_area())).override_failure_message("%s·%s" % [all[i].data.id, all[j].data.id]).is_less_equal(0.25)
	boss.health.kill()
	CommanderFormation.reset()
	assert_bool(CommanderFormation.has_slot(foes[1], p)).is_false()


func _rect(e: Enemy) -> Rect2:
	return _box(e.global_position, CommanderSpacing.drawn(e))


func _box(at: Vector2, b: Vector3) -> Rect2:
	return Rect2(at + Vector2(-b.x * 0.5, b.z - b.y), Vector2(b.x, b.y))


## 큰 대장의 머리 뒤·비스듬한 옆에서 통째로 가려지던 자리는 떨어진 것으로 세지 않는다 (쓰시마 해적 두목, 12-29 재기).
func test_apart_sees_the_drawn_picture() -> void:
	var boss := Vector3(398, 696, 180)
	var me := Vector3(74, 163, 27)
	for off: Vector2 in [Vector2(-156, -394), Vector2(173, 222), Vector2(119, 197)]:
		var r := _box(off, me)
		assert_float(r.intersection(_box(Vector2.ZERO, boss)).get_area() / r.get_area()).is_greater(0.0)
	for i in 400:  # 고른 격자
		var off := Vector2(-400 + (i % 20) * 42, -900 + (i / 20) * 72)
		if DrawnApart.apart(off, me, boss) >= 1.0:
			var r := _box(off, me)
			assert_float(r.intersection(_box(Vector2.ZERO, boss)).get_area() / r.get_area()).is_less_equal(0.19)
	assert_float(DrawnApart.apart(Vector2(-156, -394), me, boss)).is_less(1.0)
	assert_vector(DrawnApart.push(Vector2(-156, -394), me, boss, true)).is_not_equal(Vector2.ZERO)


## 끄면 무사·중장은 자리가 없다 (전후 짝).
func test_off_keeps_the_old_rows() -> void:
	var w := _world()
	var off := CommanderSpacing.data().duplicate() as CommanderSpacingData
	off.rank_on = false
	CommanderSpacing.override = off
	_foe("waegun_commander", Vector2(0, -230), w[1], w[0])
	var h := _foe("waegun_heavy", Vector2(-10, -225), w[1], w[0])
	var c := _foe("waegun_elite", Vector2(10, -225), w[1], w[0])
	assert_bool(CommanderFormation.has_slot(h, w[1])).is_false()
	assert_bool(CommanderFormation.has_slot(c, w[1])).is_true()
	assert_vector(BossRanks.go_in(c, w[1], Vector2(3, 4), 100.0)).is_equal(Vector2(3, 4))


## 대장이 물러나는 자리에 옆 적장이 서 있으면 비낀 쪽으로 튼다. 비었으면 그대로.
func test_boss_steps_into_the_open() -> void:
	var w := _world()
	var boss := _foe("waegun_commander", Vector2(0, -230), w[1], w[0])
	assert_vector(BossRanks.open_dir(boss, Vector2.UP, 250.0)).is_equal(Vector2.UP)
	var c := _foe("waegun_elite", Vector2(0, -480), w[1], w[0])
	var to := boss.global_position + BossRanks.open_dir(boss, Vector2.UP, 250.0) * 250.0
	assert_float(DrawnApart.apart(to - c.global_position, DrawnApart.body_of(boss), DrawnApart.body_of(c))).is_greater_equal(1.0)


## 벽 쪽이 가까워도 벽으로는 빠지지 않는다: 열린 쪽으로 돌아 나온다.
func test_way_out_is_never_into_a_wall() -> void:
	var w := _world()
	var sp := EnemySpawner.new()
	sp.set_physics_process(false)
	sp.set_process(false)
	(w[0] as Node).add_child(sp)
	var boss := Vector3(150, 342, 88)
	var c := _foe("waegun_elite", Vector2(100, 40), w[1], sp)
	assert_vector(DrawnApart.way_out(c, Vector2(60, 0), boss)).is_equal(Vector2.RIGHT)
	sp.arena_rect = Rect2(-600, -600, 720, 1200)
	assert_float(DrawnApart.way_out(c, Vector2(60, 0), boss).x).is_less_equal(0.0)


## 뒷줄 자리는 네 영웅의 칼 거리 어디서나 제 공격이 닿는 데다 (북잡이 사거리 210이 앞줄 + 60 밖에 서서 못 치던 것).
func test_back_row_can_strike_from_its_place() -> void:
	var w := _world()
	var e := _foe("waegun_drummer", Vector2(0, -200), w[1], w[0])
	for ring: float in [135.0, 200.0, 220.0, 275.0]:
		assert_float(BossRanks.back_row(e, ring)).is_less_equal(maxf(e.attack.data.trigger_range, e.data.preferred_range))


## 밀기는 끝에서 0부터: 경계에서 튕기며 떨지 않는다.
func test_push_fades_at_the_edge() -> void:
	var a := Vector3(100, 200, 90)
	var edge := DrawnApart.box(a, a).x * CommanderSpacing.data().rank_push
	assert_float(DrawnApart.push(Vector2(edge * 0.99, 0), a, a, true).length()).is_less(0.2)
	assert_float(DrawnApart.push(Vector2(edge * 0.5, 0), a, a, true).length()).is_greater(0.7)


## 옆걸음이 막혀 꺾여도, 물러나던 걸음이 영웅에게 다가서는 걸음이 되지는 않는다.
func test_step_never_turns_toward_the_hero() -> void:
	var w := _world()
	var boss := _foe("waegun_commander", Vector2(0, -230), w[1], w[0])
	boss.target = w[1]
	_foe("waegun_elite", Vector2(180, -300), w[1], w[0])
	var hero := (w[1] as Node2D).global_position
	var dir := Vector2(1.0, -0.4).normalized()
	var to := boss.global_position + BossRanks.open_dir(boss, dir, 180.0) * 180.0
	assert_float(to.distance_to(hero)).is_greater_equal(boss.global_position.distance_to(hero))


## 자리에 멈춘 북잡이도 영웅이 조금 물러나 안 닿으면, 칠 때가 됐으니 따라가 닿는 데 선다.
func test_back_row_follows_when_the_hero_backs_off() -> void:
	var w := _world()
	var p: Player = w[1]
	_foe("waegun_commander", Vector2(0, -230), p, w[0])
	var e := _foe("waegun_drummer", Vector2(150, -120), p, w[0])
	for i in 300:
		_now += 1.0 / 60.0
		CommanderFormation.has_slot(e, p)
		e.global_position += CommanderFormation.part(e, CommanderFormation.walk(e, p, 130.0), p, 130.0) / 60.0
	var reach := e.attack.data.trigger_range
	assert_float(e.global_position.distance_to(p.global_position)).is_less_equal(reach)
	assert_vector(CommanderFormation.walk(e, p, 130.0)).is_equal(Vector2.ZERO)  # 멈춰 섰다
	p.global_position = e.global_position + (p.global_position - e.global_position).normalized() * (reach + 25.0)
	_now += 0.2
	e.attack._cooldown = 0.0
	e.attack.hold_left = 0.0
	CommanderFormation.has_slot(e, p)
	assert_float(CommanderFormation.walk(e, p, 130.0).length()).is_greater(50.0)


## 대장 곁의 영웅을 치러 가면 대장 그림에 안 겹친 채 닿는 자리에 선다 (대장이 곧장 가는 길을 막아도, 네 대장). 37 독립 읽기: 앞에서 서성이던 것.
func test_reaches_the_hero_beside_the_boss() -> void:
	for c: Array in [["tsushima_pirate_chief", Vector2(210, 0)], ["cc_frog", Vector2(170, 0)], ["mukpodo_squirrel", Vector2(120, 50)], ["waegun_commander", Vector2(90, 0)]]:
		var w := _world()
		var p: Player = w[1]
		CommanderMoves.reset()
		var boss := _foe(c[0], c[1], p, w[0])
		var e := _foe("waegun_heavy", (c[1] as Vector2).rotated(1.2).normalized() * 260.0, p, w[0])
		var t := 0.0
		while t < 6.0 and e.global_position.length() > e.attack.data.trigger_range:
			t += 1.0 / 60.0
			_now += 1.0 / 60.0
			assert_bool(CommanderFormation.has_slot(e, p)).is_true()
			var v := BossRanks.go_in(e, p, -e.global_position.normalized() * e.move_speed, e.move_speed)
			e.global_position += CommanderFormation.part(e, v, p, e.move_speed) / 60.0
		assert_float(t).override_failure_message("%s: %s" % [c[0], e.global_position]).is_less(6.0)
		assert_float(DrawnApart.apart(e.global_position - boss.global_position, DrawnApart.body_of(e), DrawnApart.body_of(boss))).is_greater_equal(0.98)
		(w[0] as Node).free()


## 겹치지 않고는 닿을 데가 없으면 (영웅이 큰 대장 품 안) 겹쳐 서지 않는다.
func test_no_spot_inside_a_big_boss() -> void:
	var w := _world()
	var p: Player = w[1]
	var boss := _foe("tsushima_pirate_chief", Vector2(0, 60), p, w[0])
	var e := _foe("waegun_heavy", Vector2(0, -640), p, w[0])
	CommanderFormation.has_slot(e, p)
	assert_vector(RanksStrike.spot_for(e, p, boss)).is_equal(Vector2.INF)
	assert_bool(RanksStrike.going(e)).is_false()


## 서 있는 대장은 겹쳐도 선 자세로 옆으로 미끄러지지 않는다.
func test_standing_boss_does_not_slide() -> void:
	var w := _world()
	var p: Player = w[1]
	var boss := _foe("waegun_commander", Vector2(0, -140), p, w[0])
	var e := _foe("waegun_heavy", Vector2(60, -140), p, w[0])
	CommanderFormation.has_slot(e, p)
	assert_vector(BossRanks.skirt(boss, Vector2.ZERO, 100.0)).is_equal(Vector2.ZERO)


## 화면 밖의 적장은 자리 곁이라도 서 있지 않고 들어오고, 밖에 오래 있었으면 따라붙기 배율 (OffscreenCatchup)만큼 빨리 걷는다. 안에서는 제 걸음.
func test_offscreen_foe_comes_in_fast() -> void:
	var w := _world()
	var p: Player = w[1]
	var cam := Camera2D.new()
	(w[0] as Node).add_child(cam)
	cam.make_current()
	_foe("waegun_commander", Vector2(0, -200), p, w[0])
	var half := CommanderFormation.view_half(p)
	var e := _foe("waegun_heavy", Vector2(half.x + 120.0, 0), p, w[0])
	var v := Vector2.ZERO
	for i in 120:
		_now += 1.0 / 60.0
		CommanderFormation.has_slot(e, p)
		v = BossRanks.walk(e, p, Vector2(half.x - 60.0, 0), e.move_speed)
	assert_float(v.x).is_less(0.0)
	assert_float(v.length()).is_greater(e.move_speed * 1.6)
	e.global_position = Vector2(half.x - 100.0, 0)
	assert_float(BossRanks.walk(e, p, Vector2(half.x - 60.0, 0), e.move_speed).length()).is_less_equal(e.move_speed * 1.51)


## 자리를 여러 틱에 나눠 재도 한 번에 잰 것과 같은 자리다.
func test_measure_in_batches() -> void:
	var w := _world()
	var p: Player = w[1]
	_foe("mukpodo_squirrel", Vector2(60, -180), p, w[0])
	var foes: Array[Enemy] = []
	for i in 5:
		foes.append(_foe("waegun_heavy", Vector2.from_angle(i * 0.9) * 220.0, p, w[0]))
	CommanderFormation.has_slot(foes[0], p)
	BossRanks._measure(p)
	var all := BossRanks._places.duplicate()
	_now += 0.2
	CommanderFormation.has_slot(foes[0], p)
	for i in 4:
		BossRanks.place_of(foes[0], p)
		_now += 1.0 / 60.0
	assert_dict(BossRanks._job).is_empty()
	for k: int in all:
		assert_vector(BossRanks._places[k]).is_equal_approx(all[k], Vector2.ONE)


## 대장 너머의 자리로는 그림을 뚫지 않고 둘러 간다 (네 방향 어디서든 끝내 닿는다).
func test_walks_around_the_boss_picture() -> void:
	var a := Vector3(90, 205, 40)
	var b := Vector3(268, 314, 58)
	for turn in 4:
		var at := Vector2(-330, 10).rotated(turn * PI * 0.5)
		var to := Vector2(330, 40).rotated(turn * PI * 0.5)
		var least := INF
		for i in 600:
			if at.distance_to(to) < 12.0:
				break
			at += DrawnApart.around(at, to, (to - at).limit_length(200.0), a, b, 0.1) * 0.05
			least = minf(least, DrawnApart.apart(at, a, b))
		assert_float(at.distance_to(to)).is_less(20.0)
		assert_float(least).is_greater(0.9)


## 덮인 채 맞으면 때린 쪽으로 짧게 한 번 밀리고 (0.2초 안, 40px 안) 그친다. 반대쪽으로 맞았거나 안 겹쳤으면 그대로.
func test_shove_is_one_short_knock() -> void:
	var w := _world()
	var p: Player = w[1]
	_foe("waegun_commander", Vector2(0, -230), p, w[0])
	var e := _foe("waegun_heavy", Vector2(20, -220), p, w[0])
	CommanderFormation.has_slot(e, p)
	var from := e.global_position
	e._last_hit_dir = -RanksShove.out_of(e)
	RanksShove.tick(e, 1.0 / 60.0)
	assert_vector(e.global_position).is_equal(from)
	e._last_hit_dir = RanksShove.out_of(e).rotated(0.5)
	var last := 0
	for i in 30:  # 0.5초 (shove_rest 안)
		var was := e.global_position
		RanksShove.tick(e, 1.0 / 60.0)
		last = i if e.global_position != was else last
		_now += 1.0 / 60.0
	assert_int(last).is_less_equal(12)
	assert_float(from.distance_to(e.global_position)).is_between(15.0, 40.0)


## 때린 쪽을 45도까지만 튼다.
func test_shove_follows_the_hit() -> void:
	assert_vector(RanksShove.turned(Vector2.RIGHT, Vector2.LEFT)).is_equal(Vector2.ZERO)
	assert_vector(RanksShove.turned(Vector2.RIGHT, Vector2.ZERO)).is_equal(Vector2.ZERO)
	assert_float(absf(RanksShove.turned(Vector2.RIGHT, Vector2(0.1, 1.0)).angle())).is_equal_approx(PI * 0.25, 0.01)


## 그림이 넓은 대장일수록 옆을 넓게 쓰되 등 뒤는 비운다.
func test_wide_boss_uses_wider_sides() -> void:
	var d := CommanderSpacing.data()
	assert_float(DrawnApart.reach_deg(Vector3(130, 300, 78), d)).is_equal(d.rank_reach)
	assert_float(DrawnApart.reach_deg(Vector3(398, 696, 121), d)).is_equal(d.rank_reach + d.big_max)
	assert_float(d.rank_reach + d.big_max).is_less_equal(135.0)


## 마주 걸어오는 두 큰 몸은 한쪽만 기다린다 (둘 다 서거나 둘 다 뚫지 않게).
func test_one_of_two_walkers_waits() -> void:
	var w := _world()
	var p: Player = w[1]
	_foe("waegun_commander", Vector2(0, -500), p, w[0])
	var a := _foe("waegun_heavy", Vector2(-60, 250), p, w[0])
	var b := _foe("waegun_heavy", Vector2(60, 250), p, w[0])
	CommanderFormation.has_slot(a, p)
	a.velocity = Vector2(150, 0)
	b.velocity = Vector2(-150, 0)
	var va := BossRanks._way(a, p, Vector2(250, 250), 150.0).length()
	var vb := BossRanks._way(b, p, Vector2(-250, 250), 150.0).length()
	assert_float(minf(va, vb)).is_less(40.0)
	assert_float(maxf(va, vb)).is_greater(100.0)
