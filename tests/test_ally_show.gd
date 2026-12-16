extends GdUnitTestSuite
## 아군 사건 모습 (AllyShowData·AllyShowPlan·AllyShow, 메인 12-13 안 C 1단계): 모습은 보이기만 하고 판정·박자·자리는 그대로,
## 쉬는 동안엔 안 그린다, 아군 세 사건은 쪽빛 옅은 예고 + 모습이 붙어 있다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const YI := preload("res://data/heroes/yi_sun_sin.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const VIEW := Rect2(-360, -640, 720, 1280)
const ALLY_EVENTS := ["hansan_allied_barrage", "silla_cavalry", "gyeongbok_singijeon"]


func after_test() -> void:
	for n in get_children():
		if n is StageHazards:
			n.free()


func _host() -> StageHazards:
	var hz := StageHazards.new()
	add_child(hz)
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	h.max = 100
	h.current = 100
	p.add_child(h)
	add_child(p)
	p.hero = YI
	p.set_physics_process(false)
	hz.player = p
	return hz


func _enemy(pos: Vector2, managed: bool = true) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e) if managed else e)
	e.set_physics_process(false)
	e.global_position = pos
	e.health.max = 999
	e.health.current = 999
	return e


func _event(name: String) -> BattleEventData:
	return load("res://data/stages/hazards/%s.tres" % name) as BattleEventData


func test_ally_events_are_indigo_faint_and_have_a_show() -> void:
	for n: String in ALLY_EVENTS:
		var d := _event(n)
		assert_int(d.side).is_equal(BattleEventData.Camp.ALLY)
		assert_object(d.show).override_failure_message(n).is_not_null()
		assert_object(d.show.atlas).override_failure_message(n).is_not_null()
		assert_float(d.rim_alpha).is_equal(0.0)  # 아군은 테 없이 옅은 번짐 + 모습 (12-13 그림 검사: 고리가 도형처럼 읽힘)
		var c := d.tell_color()
		assert_float(c.b).override_failure_message(n).is_greater(c.r + 0.3)  # 쪽빛: 빨강(적 예고)·금(무력화 성공) 아님
	assert_int(_event("silla_cavalry").show.kind).is_equal(AllyShowData.Kind.RIDERS)
	assert_int(_event("hansan_allied_barrage").show.kind).is_equal(AllyShowData.Kind.SHIPS)
	assert_int(_event("gyeongbok_singijeon").show.kind).is_equal(AllyShowData.Kind.ROCKETS)


func test_ships_sit_on_both_flanks_inside_the_view_height() -> void:
	var size := Vector2(200, 120)
	var mixed := AllyShowPlan.ship_sides(PackedVector2Array([Vector2(-200, 0), Vector2(150, 0)]), VIEW)
	assert_array(Array(mixed)).is_equal([-1.0, 1.0])  # 가까운 쪽 가장자리
	var one_side := AllyShowPlan.ship_sides(PackedVector2Array([Vector2(0, 0), Vector2(130, 0), Vector2(60, 0)]), VIEW)
	assert_array(Array(one_side)).is_equal([1.0, -1.0, 1.0])  # 모두 한쪽이면 하나 걸러 반대 날개 (12-13 촬영: 셋 다 오른쪽이던 것)
	var at := AllyShowPlan.ship_anchor(Vector2(0, -2000), VIEW, -1.0, size, 0.0)
	assert_float(at.x).is_equal_approx(-260.0, 0.01)
	assert_float(at.y).is_greater_equal(VIEW.position.y)


func test_shots_land_exactly_at_the_strike() -> void:
	assert_float(AllyShowPlan.flight_ratio(-0.6, 0.6)).is_equal_approx(0.0, 0.001)
	assert_float(AllyShowPlan.flight_ratio(-0.3, 0.6)).is_equal_approx(0.5, 0.001)
	assert_float(AllyShowPlan.flight_ratio(0.0, 0.6)).is_equal(-1.0)  # 닿은 뒤엔 날지 않는다
	var from := Vector2(0, 0)
	var to := Vector2(300, 0)
	assert_vector(AllyShowPlan.arc_point(from, to, 1.0, 100.0)).is_equal_approx(to, Vector2(0.01, 0.01))
	assert_float(AllyShowPlan.arc_point(from, to, 0.5, 100.0).y).is_equal_approx(-100.0, 0.01)  # 위로 솟는다


func test_riders_cross_the_line_center_at_the_strike() -> void:
	assert_float(AllyShowPlan.sweep_offset(0.0, 600.0, 1.0)).is_equal(0.0)
	assert_float(AllyShowPlan.sweep_offset(0.5, 600.0, 1.0)).is_equal_approx(600.0, 0.01)
	assert_bool(AllyShowPlan.sweeping(-0.6, 1.0, 0.0)).is_false()
	assert_bool(AllyShowPlan.sweeping(0.2, 1.0, 0.0)).is_true()


func test_puff_fades_and_alpha_envelope() -> void:
	assert_float(AllyShowPlan.puff(-0.1, 1.0, 1.5).x).is_less(0.0)
	assert_float(AllyShowPlan.puff(1.1, 1.0, 1.5).x).is_less(0.0)
	assert_float(AllyShowPlan.puff(0.5, 1.0, 1.5).y).is_greater(0.0)
	assert_float(AllyShowPlan.body_alpha(-1.3, 1.3, 0.3, 0.3, 0.7)).is_equal(0.0)  # 예고 시작
	assert_float(AllyShowPlan.body_alpha(-0.5, 1.3, 0.3, 0.3, 0.7)).is_equal(1.0)
	assert_float(AllyShowPlan.body_alpha(1.1, 1.3, 0.3, 0.3, 0.7)).is_equal(0.0)  # 친 뒤 바램


## 12-15 안 ㄱ+ㄴ+ㄹ: 배는 화면 밖에서 들어와 쏘기 전에 서고, 쏠 때 바깥으로 밀리며 뱃머리를 들고, 친 뒤 바깥으로 빠져 사라진다.
func test_ships_sail_in_recoil_and_sail_out() -> void:
	var d := _event("hansan_allied_barrage").show
	var warn := 1.3
	var launch := PackedFloat32Array([-(d.fly_time + d.shot_stagger)])
	assert_float(AllyShowPlan.ship_offset(-warn, warn, d, 190.0, launch).x).is_greater(190.0)  # 처음엔 화면 밖
	assert_float(AllyShowPlan.ship_offset(launch[0] - 0.01, warn, d, 190.0, launch).x).is_less(5.0)  # 쏘기 전 제자리
	var kick := AllyShowPlan.ship_offset(launch[0] + d.recoil_time * d.recoil_peak, warn, d, 190.0, launch)
	assert_float(kick.x).is_greater(d.recoil_px * 0.9)  # 반동으로 밀림 (꼭대기 = 1)
	assert_float(kick.y).is_greater(0.0)  # 뱃머리 듦
	assert_float(AllyShowPlan.ship_offset(d.exit_start + d.exit_time, warn, d, 190.0, launch).x).is_greater(190.0)  # 빠져나감
	assert_float(AllyShowPlan.ship_alpha(d.exit_start + d.exit_time, warn, d)).is_equal(0.0)
	assert_float(AllyShowPlan.ship_alpha(-0.5, warn, d)).is_equal(1.0)
	assert_float(AllyShowPlan.recoil_kick(-0.01, 0.4)).is_equal(0.0)
	assert_float(AllyShowPlan.recoil_kick(0.4, 0.4)).is_equal(0.0)
	assert_float(d.flash_color.r).is_greater(d.flash_color.g + 0.3)  # 주황 (금색 아님: 초록이 낮다)
	assert_float(d.flash_color.g).is_greater(0.4)  # 붉은색 아님


func test_show_follows_the_event_and_rests_at_zero() -> void:
	for n: String in ALLY_EVENTS:
		var hz := _host()
		var d := _event(n)
		hz.setup([d] as Array[StageHazardData])
		var ev := hz.get_child(0) as BattleEvent
		var show := ev.get_node_or_null("AllyShow") as AllyShow
		assert_object(show).override_failure_message(n).is_not_null()
		show._physics_process(0.016)
		assert_bool(show.active()).is_false()  # 쉬는 동안 안 그린다
		var foe := _enemy(Vector2(0, -300), false)
		ev.begin_warn()
		ev.clock.warn = d.warn_time
		show._physics_process(0.016)
		assert_bool(show.active()).is_true()
		assert_float(show.u).is_less(0.0)
		ev.clock.warn = -1.0
		ev.strike()
		show._physics_process(0.016)
		assert_float(show.u).is_equal(0.0)  # 치는 순간 = 0
		for i in 400:
			show._physics_process(0.016)
		assert_bool(show.active()).override_failure_message(n).is_false()  # 다 그린 뒤 다시 쉼
		foe.free()
		hz.free()


func test_show_does_not_change_the_strike_or_the_spots() -> void:
	var results := []
	for with_show in [true, false]:
		var hz := _host()
		var d := _event("hansan_allied_barrage").duplicate() as BattleEventData
		if not with_show:
			d.show = null
		hz.setup([d] as Array[StageHazardData])
		var ev := hz.get_child(0) as BattleEvent
		var es: Array[Enemy] = [_enemy(Vector2(0, -300), false), _enemy(Vector2(40, -280), false), _enemy(Vector2(-200, -100), false)]
		hz.player.global_position = Vector2.ZERO
		ev.begin_warn()
		var spots := ev.spots.duplicate()
		ev.strike()
		var hp := []
		for e in es:
			hp.append(e.health.current)
		results.append([spots, ev.last_enemy_hits, hp])
		for e in es:
			e.free()
		hz.free()
	assert_array(results[0][0]).is_equal(results[1][0])  # 자리 고르기 rng 그대로
	assert_int(results[0][1]).is_equal(results[1][1])
	assert_array(results[0][2]).is_equal(results[1][2])


## 독립 검토 12-13: 그림 코드(_draw)를 종류마다 예고·치는 순간·남은 모습에서 실제로 끝까지 돌린다 (null·범위 오류가 나면 draws가 안 는다).
func test_each_kind_draws_through_the_timeline() -> void:
	for n: String in ALLY_EVENTS:
		var hz := _host()
		var d := _event(n)
		hz.setup([d] as Array[StageHazardData])
		var ev := hz.get_child(0) as BattleEvent
		var show := ev.show_node
		var foe := _enemy(Vector2(0, -300), false)
		ev.begin_warn()
		ev.clock.warn = d.warn_time
		var before := show.draws
		var most := 0
		for u: float in [-d.warn_time + 0.05, -d.show.fly_time * 0.5, -0.02]:
			ev.clock.warn = -u
			show._physics_process(0.0)
			show.queue_redraw()
			await get_tree().process_frame
			most = maxi(most, show.stamps)
		# 가장 바쁜 때 그린 칸: 배 = 자리마다 배+그림자+포탄, 기병 = 무리마다 몸+그림자, 신기전 = 자리 × 발 수
		var want := {AllyShowData.Kind.SHIPS: ev.spots.size() * 3, AllyShowData.Kind.RIDERS: d.show.body_count * 2,
			AllyShowData.Kind.ROCKETS: ev.spots.size() * d.show.shots_per_spot}
		var extra := 180 if AllyLook.on(d.show.look) else 20  # 새 모습(띠·자취)은 마디마다 한 칸
		assert_int(most).override_failure_message("%s stamps %d" % [n, most]).is_between(want[d.show.kind], want[d.show.kind] * 4 + extra)
		ev.clock.warn = -1.0
		ev.strike()
		for i in 4:
			show._physics_process(0.2)
			show.queue_redraw()
			await get_tree().process_frame
		assert_int(show.draws - before).override_failure_message(n).is_greater_equal(6)
		for i in 60:
			show._physics_process(0.1)
		assert_bool(show.active()).override_failure_message(n).is_false()  # after_time 뒤 쉼으로
		assert_float(show.after_time()).override_failure_message(n).is_less(5.0)  # 기병 뒤 무리 늦음이 줄 길이로 잡힘 (0이면 150초)
		foe.free()
		hz.free()


func test_begin_follows_begin_warn_spots() -> void:
	var hz := _host()
	var d := _event("silla_cavalry")
	hz.setup([d] as Array[StageHazardData])
	var ev := hz.get_child(0) as BattleEvent
	var foe := _enemy(Vector2(0, -300), false)
	ev.begin_warn()
	assert_array(Array(ev.show_node._spots)).is_equal(Array(ev.spots))  # 예고 자리를 같은 순간 붙잡는다 (틀 순서에 안 기댄다)
	foe.free()
	hz.free()


## 독립 검토 12-13: 기병 무리는 줄 끝 밖에서 출발해 맨 뒤 무리까지 줄 끝 밖으로 빠져나간 뒤에 사라진다.
func test_riders_start_and_end_beyond_the_line() -> void:
	var d := _event("silla_cavalry").show
	var half_run := 500.0 + d.body_width
	var back := float(d.body_count - 1) * d.body_gap * 0.5
	assert_float(AllyShowPlan.sweep_offset(-d.sweep_time * 0.5, half_run, d.sweep_time)).is_equal_approx(-half_run, 0.01)
	var end := d.sweep_time * 0.5 + AllyShowPlan.sweep_tail(d, half_run)
	assert_float(AllyShowPlan.sweep_offset(end, half_run, d.sweep_time) - back).is_greater_equal(half_run - 0.01)
	assert_float(AllyShowPlan.after_window(d, half_run)).is_greater(end)


func test_scatter_follows_the_spot_count() -> void:
	var hz := _host()
	var d := _event("gyeongbok_singijeon").duplicate() as BattleEventData
	hz.setup([d] as Array[StageHazardData])
	var ev := hz.get_child(0) as BattleEvent
	var foe := _enemy(Vector2(0, -300), false)
	ev.begin_warn()
	assert_int(ev.show_node._jit.size()).is_equal(ev.spots.size() * d.show.shots_per_spot)
	d.count = 2
	ev.begin_warn()
	assert_int(ev.show_node._jit.size()).is_equal(2 * d.show.shots_per_spot)
	foe.free()
	hz.free()
