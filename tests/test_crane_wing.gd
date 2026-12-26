extends GdUnitTestSuite
## 한산 학익진 (33): 날개 모양(펴짐·오므라듦·거울), 쏘는 차례(왼쪽 끝 → 오른쪽 끝), 화면 안 졸병 모두 쓰러짐 · 정예 몫 · 우두머리 0.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const EVENT := preload("res://data/stages/setpieces/hansan_crane_wing.tres")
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
	h.max = 100
	h.current = 100
	p.add_child(h)
	add_child(p)
	p.hero = HERO
	p.set_physics_process(false)
	hz.player = p
	hz.setup([EVENT] as Array[StageHazardData])
	var ev := hz.get_child(0) as BattleEvent
	ev.set_piece = null
	return ev


func _enemy(at: Vector2, boss: bool = false, elite: bool = false, hp: int = 5000) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	var d := SOLDIER.duplicate() as EnemyData
	d.is_boss = boss
	d.is_elite = elite
	e.data = d
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	e.health.max = hp
	e.health.current = hp
	return e


func test_wings_mirror_open_wide_and_close() -> void:
	var d := EVENT.show.wing
	var warn := EVENT.warn_time
	for slot in d.ships:
		var open_l := CraneWingPlan.ship_at(d, slot, -1.0, -0.3, warn, VIEW)
		var open_r := CraneWingPlan.ship_at(d, slot, 1.0, -0.3, warn, VIEW)
		assert_float(open_l.x).is_equal_approx(-open_r.x, 0.01)
		assert_float(open_l.y).is_equal_approx(open_r.y, 0.01)
		assert_float(open_r.x).override_failure_message("배 %d 펴짐" % slot).is_greater(VIEW.x * 0.25)
	var tip := d.ships - 1  # 날개 끝이 가장 높고, 오므라들면 가운데로 온다
	var open_tip := CraneWingPlan.ship_at(d, tip, 1.0, -0.3, warn, VIEW)
	var shut_tip := CraneWingPlan.ship_at(d, tip, 1.0, 0.15, warn, VIEW)
	assert_float(open_tip.y).is_less(CraneWingPlan.ship_at(d, 0, 1.0, -0.3, warn, VIEW).y - VIEW.y * 0.4)
	assert_float(shut_tip.x).is_less(open_tip.x - VIEW.x * 0.1)
	assert_float(CraneWingPlan.gone(d, 0.0)).is_equal(0.0)
	assert_float(CraneWingPlan.gone(d, d.leave.y)).is_equal(1.0)


func test_guns_run_from_left_tip_to_right_tip_then_middle_last() -> void:
	var d := EVENT.show.wing
	assert_that(CraneWingPlan.ship_of(d, 0)).is_equal(Vector2i(d.ships - 1, -1))
	assert_that(CraneWingPlan.ship_of(d, d.ships * 2 - 1)).is_equal(Vector2i(d.ships - 1, 1))
	var s := EVENT.sweep
	var last := -INF
	for x: float in [0.0, 0.1, 0.2, 0.3, 0.7, 0.8, 0.9, 1.0]:
		var t := SetPieceSweep.land_u(s, x)
		assert_float(t).override_failure_message("x %.1f" % x).is_greater(last)
		assert_float(t).is_less(0.0)
		last = t
	assert_float(SetPieceSweep.land_u(s, 0.5)).is_equal(0.0)
	assert_float(s.first_u - d.flight).is_greater(-EVENT.warn_time)  # 첫 포도 예고 안에서 떠난다


func test_soldiers_on_screen_all_fall_in_order_boss_untouched() -> void:
	var ev := _event()
	var view := ev.host.view_rect()
	var at := func(x: float, y: float) -> Vector2: return view.position + view.size * Vector2(x, y)
	var left := _enemy(at.call(0.05, 0.3))
	var right := _enemy(at.call(0.95, 0.8))
	var mid := _enemy(at.call(0.5, 0.1))
	var off := _enemy(at.call(1.3, 0.5))
	var elite := _enemy(at.call(0.1, 0.5), false, true)
	var boss := _enemy(at.call(0.5, 0.4), true)
	ev.begin_warn()
	ev.sweep.tick(-1.2)
	assert_int(ev.sweep.felled).is_equal(0)
	ev.sweep.tick(-0.7)
	assert_bool(left.health.is_alive()).is_false()
	assert_bool(right.health.is_alive()).is_true()
	ev.sweep.tick(-0.1)
	assert_bool(right.health.is_alive()).is_false()
	assert_bool(mid.health.is_alive()).is_true()
	assert_int(elite.health.current).is_equal(5000)
	ev.strike()
	assert_bool(mid.health.is_alive()).is_false()
	assert_int(ev.sweep.felled).is_equal(3)
	assert_int(off.health.current).is_equal(5000)
	assert_int(elite.health.current).is_equal(5000 - roundi(EVENT.enemy_damage * EVENT.commander_scale))
	assert_int(boss.health.current).is_equal(5000)


func test_wing_draws_whole_scene_then_rests() -> void:
	var ev := _event()
	_enemy(Vector2(0, -200))
	ev.begin_warn()
	var show := ev.show_node
	var wing := show.get_node("CraneWing") as CraneWing
	for u: float in [-1.4, -0.9, -0.4, -0.05]:
		ev.clock.warn = -u
		show._physics_process(0.0)
		wing._physics_process(0.0)
		await get_tree().process_frame
		assert_int(show.stamps).override_failure_message("u %.2f" % u).is_greater(0)
		assert_int(wing._idx.size()).override_failure_message("날개 u %.2f" % u).is_greater(0)
	ev.clock.warn = -1.0
	ev.strike()
	for i in 60:
		show._physics_process(0.1)
	assert_bool(show.active()).is_false()
