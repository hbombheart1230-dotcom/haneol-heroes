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
