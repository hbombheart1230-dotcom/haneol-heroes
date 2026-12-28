extends GdUnitTestSuite
## 대마도 솟는 목책 (33): 세 줄이 아래 → 위로 화면 폭 전체, 말뚝마다 다르게, 졸병은 말뚝이 솟는 때에, 장면이 끝까지 그려지고 쉰다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const EVENT := preload("res://data/stages/setpieces/tsushima_gihae.tres")
const VIEW := Vector2(660, 1174)


func after_test() -> void:
	for n in get_children():
		if n is StageHazards:
			n.free()


func _event() -> BattleEvent:
	var hz := StageHazards.new()
	add_child(hz)
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.hero = HERO
	p.set_physics_process(false)
	hz.player = p
	hz.setup([EVENT] as Array[StageHazardData])
	var ev := hz.get_child(0) as BattleEvent
	ev.set_piece = null
	return ev


func _soldier(at: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	return e


func test_rows_rise_from_bottom_and_stakes_differ() -> void:
	var d := EVENT.sweep
	var last := -EVENT.warn_time
	for y: float in [0.88, 0.6, 0.32]:
		for x: float in [0.05, 0.5, 0.95]:
			var u := d.land_u(Vector2(x, y) * VIEW, VIEW)
			assert_float(u).override_failure_message("%.2f %.2f" % [x, y]).is_between(last, -0.05)
		last = d.land_u(Vector2(0.5, y) * VIEW, VIEW) + 0.1
	var ev := _event()
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	var stakes: Array = painter.stakes
	assert_int(stakes.size()).is_equal(EVENT.show.scene.stake.count * 3)
	for i in stakes.size() - 1:
		assert_float(stakes[i][4]).is_not_equal(stakes[i + 1][4])
		assert_float(stakes[i][1]).is_not_equal(stakes[i + 1][1])
	assert_float(painter.out_of_ground(stakes[0], -1.4)).is_equal(0.0)
	assert_float(painter.out_of_ground(stakes[0], -0.0001)).is_greater(0.9)
	assert_float(painter.out_of_ground(stakes[0], 0.9)).is_equal(0.0)


## 솟는 말뚝에 걸린 졸병은 위로 튕겼다 제 높이로 떨어진다. 마지막 줄이 더 크다.
func test_felled_soldier_is_tossed_up_and_lands() -> void:
	var ev := _event()
	ev.set_physics_process(false)
	var view := ev.host.view_rect()
	var e := _soldier(view.position + view.size * Vector2(0.5, 0.88))
	var y := e.global_position.y
	var z := e.z_index
	ev.begin_warn()
	ev.sweep.tick(-0.7)
	assert_bool(e.health.is_alive()).is_false()
	var top := 0.0
	for i in 40:
		if i == 20:
			assert_int(e.z_index).is_equal(ev.show_node.z_index + 1)  # 뜬 몸은 말뚝 앞에
		ev.sweep.fly(0.0125)
		top = maxf(top, y - e.global_position.y)
	assert_float(top).is_greater(EVENT.sweep.fell_toss.x * 0.9)
	assert_int(e.z_index).is_equal(z)
	assert_float(e.global_position.y).is_equal_approx(y, 0.5)
	var rows := {}
	for k: Array in ev.show_node._ships.stakes:
		rows[k[6]] = rows.get(k[6], 0) + 1
	assert_int(rows[EVENT.show.scene.last_row]).is_equal(EVENT.show.scene.stake.count)


## 그림이 비켜 가는 몸: 영웅·중장·정예와 우두머리 (졸병은 아님).
func test_leads_hold_the_boss_too() -> void:
	var ev := _event()
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	var soldier := _soldier(Vector2(40, 40))
	var boss: Enemy = ENEMY_SCENE.instantiate()
	boss.data = load("res://data/enemies/waegun_commander.tres")
	add_child(auto_free(boss))
	boss.set_physics_process(false)
	boss.global_position = Vector2(-120, -200)
	var at: Array[Rect2] = painter.leads()
	assert_bool(at.has(SetPieceReds.body(boss.global_position, 0.0))).is_true()
	assert_bool(at.has(SetPieceReds.body(soldier.global_position, 0.0))).is_false()


## 거인(구루시마·소다)은 제 그림 크기만큼 비킨다: 머리 높이와 어깨 옆에 박힌 말뚝도 몸 아래로.
func test_giants_are_cleared_by_their_drawn_size() -> void:
	var chief := load("res://data/enemies/tsushima_pirate_chief.tres") as EnemyData
	var small: Array[Rect2] = [SetPieceReds.body(Vector2.ZERO, 0.0)]
	var giant: Array[Rect2] = [SetPieceReds.body(Vector2.ZERO, chief.look_size)]
	for at: Vector2 in [Vector2(0, -500), Vector2(260, -100)]:
		assert_bool(SetPieceReds.near_lead(at, small, 120.0)).is_false()
		assert_bool(SetPieceReds.near_lead(at, giant, 120.0)).is_true()
	assert_bool(SetPieceReds.near_lead(Vector2(500, -100), giant, 120.0)).is_false()


## 장면이 도중에 치워져도 떠 있던 몸은 제 층·제 높이로. 필살 예고 동안은 뜬 몸도 예고를 덮지 않는다.
func test_tossed_soldier_is_put_down_when_the_scene_goes() -> void:
	var ev := _event()
	ev.set_physics_process(false)
	var view := ev.host.view_rect()
	var e := _soldier(view.position + view.size * Vector2(0.5, 0.88))
	var y := e.global_position.y
	var z := e.z_index
	ev.begin_warn()
	ev.sweep.tick(-0.7)
	ev.sweep.fly(0.2)
	assert_float(y - e.global_position.y).is_greater(100.0)
	assert_int(e.z_index).is_greater(z)
	ev.show_node._ships.reds.big = true
	ev.sweep.fly(0.01)
	assert_int(e.z_index).is_equal(z)
	ev.show_node._ships.reds.big = false
	ev.sweep.fly(0.01)
	ev.host.remove_child(ev)
	assert_int(e.z_index).is_equal(z)
	assert_float(e.global_position.y).is_equal_approx(y, 0.5)
	ev.free()


func test_soldiers_fall_row_by_row_and_scene_rests() -> void:
	var ev := _event()
	var view := ev.host.view_rect()
	var low := _soldier(view.position + view.size * Vector2(0.5, 0.88))
	var high := _soldier(view.position + view.size * Vector2(0.5, 0.05))
	ev.begin_warn()
	var show := ev.show_node
	var hit := EVENT.sweep.land_u(low.global_position - view.position, view.size)
	for u: float in [hit - 0.06, hit + 0.06, -0.5]:
		ev.clock.warn = -u
		show._physics_process(0.0)
		ev.sweep.tick(u)
		assert_bool(low.health.is_alive()).override_failure_message("아랫줄 u %.2f" % u).is_equal(u < hit)
		assert_bool(high.health.is_alive()).is_true()
		await get_tree().process_frame
	assert_int(show.stamps).is_greater(20)
	ev.clock.warn = -1.0
	ev.strike()
	assert_bool(high.health.is_alive()).is_false()
	for i in 30:
		show._physics_process(0.1)
	assert_bool(show.active()).is_false()


## 한 줄 안에서 하나씩 차례로 (0.02~0.03초 차이) 적 쪽으로 기울어 솟고, 마지막 줄 앞에 숨, 가라앉기는 아랫줄부터.
func test_stakes_rise_one_by_one_and_sink_bottom_row_first() -> void:
	var ev := _event()
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	var d: PalisadeLineData = EVENT.show.scene
	var rows: Array = [[], [], []]
	for k: Array in painter.stakes:
		rows[k[8]].append(k)
	var ends: Array[Vector2] = []  # 줄마다 솟는 때 (처음, 끝)
	var sinks: Array[Vector2] = []
	for row: Array in rows:
		row.sort_custom(func(p: Array, q: Array) -> bool: return p[1] < q[1])
		for i in row.size() - 1:
			assert_float(row[i + 1][1] - row[i][1]).is_between(0.015, 0.033)
		for k: Array in row:
			assert_float(signf(k[4]) if absf(k[4]) > deg_to_rad(d.lean.y) else painter.facing(k[0])).is_equal(painter.facing(k[0]))
		ends.append(Vector2(row[0][1], row[-1][1]))
		sinks.append(Vector2(row.map(func(k: Array) -> float: return k[5]).min(), row.map(func(k: Array) -> float: return k[5]).max()))
	assert_float(ends[2].x - ends[1].y).is_greater(0.15)
	for r in 2:
		assert_float(sinks[r].x).is_less(sinks[r + 1].x)
		assert_float(sinks[r].y).is_less(sinks[r + 1].y)
	assert_float(sinks[0].x).is_greater_equal(d.stab.z)  # 창이 다 뻗은 뒤에 가라앉는다
	assert_float(sinks[2].y + d.sink_time).is_less_equal(d.after_time() + 0.001)


## 큰 타(u = 0)에 창이 모두 다 뻗어 있고, 줄마다 군사가 화면 안에 서며, 영웅 몸 위에는 서지 않는다.
func test_spears_strike_together_on_the_big_hit() -> void:
	var ev := _event()
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	var d: PalisadeLineData = EVENT.show.scene
	var size := ev.host.view_rect().size
	var hero := SetPieceReds.body(painter._hero(), 0.0)
	assert_int(painter.men.size()).is_greater_equal(d.men.count * 2)
	for m: Array in painter.men:
		assert_float(painter.stab_out(m, d.stab.x - 0.01)).is_equal(0.0)
		assert_float(painter.stab_out(m, 0.0)).is_equal_approx(1.0, 0.001)
		assert_float(painter.stab_out(m, d.stab.w + 0.03)).is_equal(0.0)
		assert_float(m[0].x).is_between(0.0, size.x)
		assert_bool(SetPieceReds.near_lead(m[0], [hero], d.men_clear, d.men.size.y * 0.5)).is_false()
		assert_float(m[0].distance_to(painter.stakes[m[4]][0])).is_less(size.x * 0.25)  # 가리는 말뚝은 바로 옆


## 창 자루가 영웅·우두머리 위를 가로지르면 몸 아래 층으로. 우두머리가 있으면 말뚝도 창도 그쪽을 향하고, 찌르는 틀이 오류 없이 그려진다.
func test_spears_yield_to_bodies_and_face_the_boss() -> void:
	var ev := _event()
	ev.set_physics_process(false)
	var boss: Enemy = ENEMY_SCENE.instantiate()
	boss.data = load("res://data/enemies/waegun_commander.tres")
	add_child(auto_free(boss))
	boss.set_physics_process(false)
	var view := ev.host.view_rect()
	boss.global_position = view.position + view.size * Vector2(0.85, 0.3)
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	for k: Array in painter.stakes:
		if k[0].x < view.size.x * 0.8:
			assert_float(painter.facing(k[0])).is_equal(1.0)
	var m: Array = painter.men[0].duplicate()
	m[1] = 1.0
	m[2] = 0.0
	var none: Array[Rect2] = []
	var foot := Vector2(-1000, -1000)
	assert_bool(painter.spear_under(m, foot, none)).is_false()
	assert_bool(painter.spear_under(m, foot, [SetPieceReds.body(foot + Vector2(150, 20), 0.0)] as Array[Rect2])).is_true()
	assert_bool(painter.spear_under(m, foot, [SetPieceReds.body(foot + Vector2(-170, 20), 0.0)] as Array[Rect2])).is_false()
	var show := ev.show_node
	for u: float in [-0.05, 0.1, 0.1, 0.3]:
		ev.clock.warn = -u
		show._physics_process(0.0)
		show.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
	assert_int(show.stamps).is_greater(20)
