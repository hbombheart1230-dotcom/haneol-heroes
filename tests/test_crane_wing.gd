extends GdUnitTestSuite
## 한산 학익진 (33): 배 자리(노 저어 들어옴·넓은 V·오므라듦·거울), 쏘는 차례(왼쪽 끝 → 오른쪽 끝), 화면 안 졸병 모두 쓰러짐 · 정예 몫 · 우두머리 0.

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


func test_ships_row_in_open_wide_v_then_close() -> void:
	var d := EVENT.show.scene as CraneWingData
	var warn := EVENT.warn_time
	var n := d.slots.size()
	var last := Vector2(0, INF)
	for slot in n:
		var l := CraneWingPlan.ship_at(d, n - 1 - slot, -0.4, warn, VIEW)
		var r := CraneWingPlan.ship_at(d, n + slot, -0.4, warn, VIEW)
		assert_float(absf(l.x + r.x)).override_failure_message("배 %d: 두 날개가 마주 봄" % slot).is_less(VIEW.x * 0.05)
		assert_float(r.x).override_failure_message("배 %d: 밖으로 벌어짐" % slot).is_greater(last.x)
		assert_float(r.y).override_failure_message("배 %d: 앞섬" % slot).is_less(last.y)
		last = r
		assert_float(CraneWingPlan.ship_at(d, n + slot, -warn, warn, VIEW).y).override_failure_message("화면 아래에서").is_greater(VIEW.y * 0.5)
	assert_float(CraneWingPlan.ship_at(d, n * 2 - 1, 0.0, warn, VIEW).x).is_less(last.x - VIEW.x * 0.08)
	# 가운데 두 배의 뱃머리는 끝까지 서로 닿지 않는다
	for u: float in [-0.6, -0.4, 0.0, 0.5]:
		var gap := CraneWingPlan.ship_at(d, n, u, warn, VIEW).x - CraneWingPlan.ship_at(d, n - 1, u, warn, VIEW).x
		assert_float(gap).override_failure_message("뱃머리 u %.1f" % u).is_greater((d.ship_scale[n] + d.ship_scale[n - 1]) * 0.5 * d.ship_width * VIEW.x)
	# 배마다 다르고, 저마다 제 포를 쏘기 전에 제자리에 선다
	for i in n * 2:
		var l := CraneWingPlan.leg(d, i)
		var x := EVENT.sweep.side_part * (i + 0.5) / n if i < n else 1.0 - EVENT.sweep.side_part * (n * 2 - i - 0.5) / n
		assert_float(l.x + l.y - warn).override_failure_message("배 %d: 늦음" % i).is_less_equal(EVENT.sweep.land_u(Vector2(x, 0.5) * VIEW, VIEW) - d.flight + 0.12)
		for k in i:
			assert_bool(d.ship_scale[i] == d.ship_scale[k] and l.y == CraneWingPlan.leg(d, k).y).is_false()
	assert_float(d.smoke_life).is_less_equal(0.5)
	assert_float(d.hold).is_less_equal(2.0 / 60.0)
	assert_int(CraneWingPlan.pillar_cell(d, -0.01)).is_equal(-1)
	assert_int(CraneWingPlan.pillar_cell(d, 0.0)).is_equal(0)


func test_guns_run_from_left_tip_to_right_tip_then_middle_last() -> void:
	var d := EVENT.show.scene as CraneWingData
	assert_that(CraneWingPlan.ship_of(d, 0)).is_equal(Vector2i(d.slots.size() - 1, -1))
	assert_that(CraneWingPlan.ship_of(d, d.slots.size() * 2 - 1)).is_equal(Vector2i(d.slots.size() - 1, 1))
	var s := EVENT.sweep
	var last := -INF
	for x: float in [0.0, 0.1, 0.2, 0.3, 0.7, 0.8, 0.9, 1.0]:
		var t := s.land_u(Vector2(x, 0.5) * VIEW, VIEW)
		assert_float(t).override_failure_message("x %.1f" % x).is_greater(last)
		assert_float(t).is_less(0.0)
		last = t
	assert_float(s.land_u(VIEW * 0.5, VIEW)).is_equal(0.0)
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
		if u < -0.5:  # 배가 들어오는 동안 거품을 떨군다
			assert_int((show._ships._froth as AllyWake).dashes()).override_failure_message("거품 u %.2f" % u).is_greater(4)
	assert_float(show.after_time()).is_greater_equal((EVENT.show.scene as CraneWingData).ship_leave.y)
	ev.clock.warn = -1.0
	ev.strike()
	for i in 60:
		show._physics_process(0.1)
	assert_bool(show.active()).is_false()


## 방패 든 졸병(정면 막기 0.3배)도, 일어나는 중인 졸병도 한 번에 쓰러진다. 숨은 몸은 건너뛰고 세지 않는다.
func test_shield_and_rising_soldiers_fall_hidden_ones_wait() -> void:
	var ev := _event()
	var at := ev.host.view_rect().position + ev.host.view_rect().size * Vector2(0.05, 0.4)
	var shield: Enemy = ENEMY_SCENE.instantiate()
	shield.data = load("res://data/enemies/waegun_heavy.tres")
	add_child(auto_free(shield))
	shield.set_physics_process(false)
	shield.global_position = at
	var hidden := _enemy(at + Vector2(10, 60))
	hidden.health.damageable = false
	ev.begin_warn()
	ev.sweep.tick(-0.6)
	assert_bool(shield.health.is_alive()).override_failure_message("방패").is_false()
	assert_bool(hidden.health.is_alive()).is_true()
	assert_int(ev.sweep.felled).is_equal(1)
	hidden.health.damageable = true
	ev.sweep.tick(-0.55)
	assert_bool(hidden.health.is_alive()).is_false()


## 큰 타 때 일어나는 중이던 졸병은 다 일어나면 쓰러진다. 큰 타 뒤에 새로 온 졸병은 그대로.
func test_soldier_rising_at_strike_falls_after() -> void:
	var ev := _event()
	ev.set_physics_process(false)
	var rising := _enemy(Vector2(0, -200))
	rising.phase_invuln = 0.3
	ev.begin_warn()
	ev.strike()
	assert_bool(rising.health.is_alive()).is_true()
	var fresh := _enemy(Vector2(60, -200))
	ev.sweep.late(0.1)
	assert_bool(rising.health.is_alive()).is_true()
	rising.phase_invuln = 0.0
	ev.sweep.late(0.1)
	assert_bool(rising.health.is_alive()).is_false()
	assert_bool(fresh.health.is_alive()).is_true()


## 날아가는 쪽: 정하면 그쪽, 정하지 않으면 영웅 반대쪽 그대로. 다음 타에는 남지 않는다.
func test_felled_soldier_flies_where_the_sweep_pushes() -> void:
	for dir: Vector2 in [Vector2.RIGHT, Vector2.ZERO]:
		var ev := _event()
		ev.sweep.d = EVENT.sweep.duplicate() as SetPieceSweepData
		ev.sweep.d.fell_dir = dir
		var e := _enemy(ev.host.view_rect().position + ev.host.view_rect().size * Vector2(0.05, 0.3))
		e.target = ev.host.player
		var from_hero := (e.global_position - ev.host.player.global_position).normalized()
		ev.begin_warn()
		ev.sweep.tick(-0.6)
		assert_bool(e.health.is_alive()).is_false()
		assert_vector(e.last_hit_dir()).is_equal_approx(dir if dir != Vector2.ZERO else from_hero, Vector2.ONE * 0.01)
		assert_bool(e.has_meta(EnemyDamage.BLOW)).is_false()
	# 영웅이 방금 친 기억이 남아 있어도 (HitBlow) 쓸기에 맞는 동안은 민 쪽이 먼저
	var m := _enemy(Vector2(0, -200))
	HitBlow.set_side(1, Vector2(0, 100), m)
	assert_bool(HitBlow.mine(m)).is_true()
	m.set_meta(EnemyDamage.BLOW, Vector2.RIGHT)
	assert_bool(HitBlow.mine(m)).is_false()
	HitBlow.clear()


## 정예·적장이 묶이는 시간은 예전 장면(0.8초의 절반)보다 길지 않다.
func test_commander_hold_is_not_longer_than_before() -> void:
	for id: String in ["hansan_crane_wing", "myeongnyang_anwi", "noryang_joint_fire", "tsushima_gihae"]:
		var act: SetPieceActData = (load("res://data/stages/setpieces/%s.tres" % id) as BattleEventData).show.act
		assert_float(act.omen_commander).override_failure_message(id).is_equal(0.8)
		assert_float(act.gust_reach).override_failure_message(id).is_less_equal(420.0)
