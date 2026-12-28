extends GdUnitTestSuite
## 전장 사건 틀 (BattleEventData·EventPlan·BattleEvent·StageHazards.event_free): 자리·모양·편 색·누구를 치는지·쉬는 틈·하나씩.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const YI := preload("res://data/heroes/yi_sun_sin.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const VIEW := Rect2(-360, -640, 720, 1280)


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


func _enemy(pos: Vector2, hp: int = 999) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	e.health.max = hp
	e.health.current = hp
	return e


func _data(shape: BattleEventData.Shape = BattleEventData.Shape.CIRCLE) -> BattleEventData:
	var d := BattleEventData.new()
	d.shape = shape
	d.radius = 100.0
	d.half_width = 50.0
	d.length = 600.0
	d.area_size = Vector2(400, 200)
	d.enemy_damage = 40
	d.hero_damage = 7
	return d


func test_covers_each_shape_with_body_radius() -> void:
	var c := _data()
	assert_bool(EventPlan.covers(c, Vector2.ZERO, 0.0, Vector2(110, 0), 12.0)).is_true()  # 몸이 걸침
	assert_bool(EventPlan.covers(c, Vector2.ZERO, 0.0, Vector2(130, 0), 12.0)).is_false()
	var l := _data(BattleEventData.Shape.LINE)
	assert_bool(EventPlan.covers(l, Vector2.ZERO, 0.0, Vector2(280, 40), 0.0)).is_true()
	assert_bool(EventPlan.covers(l, Vector2.ZERO, 0.0, Vector2(0, 80), 0.0)).is_false()
	assert_bool(EventPlan.covers(l, Vector2.ZERO, PI * 0.5, Vector2(0, 280), 0.0)).is_true()  # 세로 줄
	var a := _data(BattleEventData.Shape.AREA)
	assert_bool(EventPlan.covers(a, Vector2.ZERO, 0.0, Vector2(190, 90), 0.0)).is_true()
	assert_bool(EventPlan.covers(a, Vector2.ZERO, 0.0, Vector2(0, 130), 0.0)).is_false()


func test_push_goes_outward_and_off_the_line() -> void:
	var c := _data()
	assert_vector(EventPlan.push_dir(c, Vector2.ZERO, 0.0, Vector2(30, 0))).is_equal(Vector2.RIGHT)
	var l := _data(BattleEventData.Shape.LINE)
	assert_float(EventPlan.push_dir(l, Vector2.ZERO, 0.0, Vector2(100, -10)).y).is_less(-0.99)


func test_crowd_aim_picks_the_densest_enemy_and_centers_spread_around() -> void:
	var pts := PackedVector2Array([Vector2(-300, 0), Vector2(200, 200), Vector2(230, 210), Vector2(190, 240)])
	assert_vector(EventPlan.crowd_center(pts, 100.0, Vector2.ZERO)).is_equal(Vector2(200, 200))
	var d := _data()
	d.count = 3
	d.spread = 200.0
	var rng := RandomNumberGenerator.new()
	var cs := EventPlan.centers(d, Vector2.ZERO, VIEW, rng)
	assert_int(cs.size()).is_equal(3)
	assert_float(cs[1].length()).is_equal_approx(200.0, 0.5)


func test_only_enemy_side_tells_in_red() -> void:
	var d := _data()
	d.side = BattleEventData.Camp.ENEMY
	var red := d.tell_color()
	assert_float(red.r).is_greater(red.g + 0.2)
	d.side = BattleEventData.Camp.ALLY
	assert_float(d.tell_color().r - d.tell_color().b).is_less(0.1)  # 금 아님 (금은 무력화 성공 전용, 12-13 — 아군 쪽빛은 .tres warn_color)
	d.side = BattleEventData.Camp.BOTH
	assert_float(d.tell_color().r).is_less(0.2)  # 먹


func test_strike_respects_who_it_hits() -> void:
	var hz := _host()
	var d := _data()
	d.hits = BattleEventData.Hits.ENEMIES
	hz.setup([d] as Array[StageHazardData])
	var ev := hz.get_child(0) as BattleEvent
	var on := _enemy(Vector2(40, 0))
	var off := _enemy(Vector2(400, 0))
	hz.player.global_position = Vector2(-30, 0)
	ev.spots = PackedVector2Array([Vector2.ZERO])
	ev.strike()
	assert_int(on.health.current).is_equal(999 - 40)
	assert_int(off.health.current).is_equal(999)
	assert_bool(ev.last_hero_hit).is_false()  # 아군 포격은 영웅을 안 친다
	d.hits = BattleEventData.Hits.HERO
	ev.strike()
	assert_int(on.health.current).is_equal(999 - 40)
	assert_bool(ev.last_hero_hit).is_true()


func test_one_event_tells_at_a_time_and_rest_after_strike() -> void:
	var hz := _host()
	var a := _data()
	var b := _data()
	a.rest_after = 3.0
	hz.setup([a, b] as Array[StageHazardData])
	var ea := hz.get_child(0) as BattleEvent
	var eb := hz.get_child(1) as BattleEvent
	assert_bool(hz.event_free(eb)).is_true()
	ea.clock.warn = 0.5  # a가 예고 중
	assert_bool(hz.event_free(eb)).is_false()
	assert_bool(hz.event_free(ea)).is_true()  # 자기 자신은 막지 않는다
	ea.clock.warn = -1.0
	ea.spots = PackedVector2Array([Vector2(5000, 5000)])
	ea.strike()
	assert_bool(hz.event_free(eb)).is_false()  # 쉬는 틈
	hz.setup([a, b] as Array[StageHazardData])  # 새 구역: 쉬는 틈도 처음부터
	assert_bool(hz.event_free(hz.get_child(0))).is_true()


func test_wave_gate_without_waves_is_open() -> void:
	var hz := _host()
	assert_bool(hz.wave_at_least(3)).is_true()
	assert_bool(hz.wave_at_least(-1)).is_true()


func test_field_drift_pulls_pushes_and_slides() -> void:
	var d := _data()
	d.linger_pull = 90.0
	assert_vector(EventField.drift(d, Vector2.ZERO, 0.0, Vector2(100, 0), Vector2.ZERO)).is_equal(Vector2(-90, 0))
	d.linger_pull = 0.0
	d.linger_wind = Vector2(110, 0)
	assert_float(EventField.drift(d, Vector2.ZERO, PI * 0.5, Vector2(10, 0), Vector2.ZERO).y).is_equal_approx(110.0, 0.01)
	d.linger_wind = Vector2.ZERO
	d.linger_slide = 150.0
	assert_vector(EventField.drift(d, Vector2.ZERO, 0.0, Vector2(10, 0), Vector2(0, 40))).is_equal(Vector2(0, 150))
	assert_vector(EventField.drift(d, Vector2.ZERO, 0.0, Vector2(10, 0), Vector2.ZERO)).is_equal(Vector2.ZERO)  # 서 있으면 안 미끄러짐


func test_lingering_field_holds_other_events_and_moves_the_hero_in() -> void:
	var hz := _host()
	var a := _data()
	a.hero_damage = 0
	a.enemy_damage = 0
	a.linger_time = 2.0
	a.linger_pull = 120.0
	a.rest_after = 0.0
	hz.setup([a, _data()] as Array[StageHazardData])
	var ea := hz.get_child(0) as BattleEvent
	hz.player.global_position = Vector2(60, 0)
	ea.spots = PackedVector2Array([Vector2.ZERO])
	ea.strike()
	assert_bool(ea.last_hero_hit).is_false()  # 피해 0이면 맞음 없음
	assert_bool(ea.lingering()).is_true()
	hz._quiet_until = -1000.0  # 쉬는 틈과 따로: 남은 자리 자체가 막는지
	assert_bool(hz.event_free(hz.get_child(1))).is_false()  # 남은 소용돌이도 위험 하나
	ea._physics_process(0.1)
	assert_bool(hz.player.cc_guard.pulling()).is_true()  # 가운데로 끌림 (CcGuard 끌림 칸)
	assert_float(hz.player.cc_guard.pull_dir().x).is_less(0.0)
	assert_vector(ea.flee_dir(hz.player.global_position, 20.0)).is_not_equal(Vector2.ZERO)


## 바람 자리 안에선 '이어서 밀린 초'가 끊기지 않고 쌓인다 (버티는 자세, 12-27: 0.1초마다 처음부터 다시 세던 것).
func test_wind_time_adds_up_inside_the_field() -> void:
	var d := _data()
	d.linger_wind = Vector2(110, 0)
	var hz := _host()
	var p := hz.player
	var t := 0.0
	while t < 1.0:
		t += 1.0 / 60.0
		p.global_position = Vector2.ZERO
		EventField.apply(d, PackedVector2Array([Vector2.ZERO]), 0.0, hz, 1.0 / 60.0)
		p.cc_guard.pull_step(1.0 / 60.0)
		p.hinder.tick(1.0 / 60.0)
	assert_float(p.hinder.wind_secs).is_greater(0.9)
	assert_float(p.hinder.wind_dir.x).is_equal_approx(1.0, 0.01)


func test_spots_keep_off_a_big_boss() -> void:
	var out := EventPlan.keep_off(PackedVector2Array([Vector2(100, 0), Vector2(0, -600)]), PackedVector2Array([Vector2.ZERO]), 420.0, VIEW)
	assert_float(out[0].length()).is_greater_equal(419.0)
	assert_vector(out[1]).is_equal(Vector2(0, -600))


## 예고 채움은 맞는 자리에 (32): 원점에서 먼 곳에 비스듬히 놓은 줄도, 획의 네 모서리가 모두 판정 안이고 줄의 끝에서 끝까지 덮는다.
func test_line_fill_lies_on_the_judged_strip_far_from_origin() -> void:
	var l := _data(BattleEventData.Shape.LINE)
	var half := Vector2(l.length * 0.5, l.half_width)
	var at := Vector2(2000, 1500)
	for deg: float in [0.0, 17.0, 60.0, 100.0, -35.0]:
		var ang := deg_to_rad(deg)
		var lo := INF
		var hi := -INF
		for s: Array in InkPaint.fill_strokes(Rect2(-half, half * 2.0), 1.0, 4, at, ang):
			var side := ((s[1] - s[0]) as Vector2).normalized().orthogonal() * float(s[2]) * 0.5
			for q: Vector2 in [s[0] + side, s[0] - side, s[1] + side, s[1] - side]:
				assert_bool(EventPlan.covers(l, at, ang, q, 0.1)).is_true()
				var u := (q - at).dot(Vector2.from_angle(ang))
				lo = minf(lo, u)
				hi = maxf(hi, u)
		assert_float(lo).is_equal_approx(-half.x, 0.5)
		assert_float(hi).is_equal_approx(half.x, 0.5)


## 자리와 각도를 안 주면 예전 그대로 (깃발·두루마리·한산 포격이 같이 쓴다).
func test_fill_strokes_only_move_and_turn() -> void:
	var r := Rect2(-300, -50, 600, 100)
	var base := InkPaint.fill_strokes(r, 2.0, 4)
	var moved := InkPaint.fill_strokes(r, 2.0, 4, Vector2(70, -30), 0.4)
	assert_int(moved.size()).is_equal(base.size())
	for i in base.size():
		assert_vector(moved[i][0]).is_equal_approx(Vector2(70, -30) + (base[i][0] as Vector2).rotated(0.4), Vector2.ONE * 0.01)
		assert_float(moved[i][2]).is_equal(base[i][2])


## 그리기 함수가 InkPaint의 획 앞에 제 자리를 걸어 두지 않는다 (걸어도 지워진다).
func test_event_fill_hands_its_place_to_the_brush() -> void:
	var src := (load("res://scripts/world/hazards/battle_event.gd") as GDScript).source_code
	var f := src.substr(src.find("func _shape_fill"), 700)
	assert_str(f).not_contains("draw_set_transform")
	assert_str(f).contains("seed, 4, s, angle")


## 아군의 줄 사건은 바닥 번짐이 없다: 채움이 제자리에 그려지게 고친 뒤에도 푸른 띠가 새로 나타나지 않게 (32, 메인 12-27). 모습과 튐이 자리를 보여 준다.
func test_ally_lines_paint_no_floor_fill() -> void:
	var n := 0
	for dir: String in ["res://data/stages/hazards/", "res://data/stages/setpieces/"]:
		for file in ResourceLoader.list_directory(dir):
			var d := load(dir + file) as BattleEventData if file.ends_with(".tres") else null
			if d and d.side == BattleEventData.Camp.ALLY and d.shape != BattleEventData.Shape.CIRCLE and d.art == null:
				n += 1
				assert_vector(d.fill_alpha).override_failure_message(file).is_equal(Vector2.ZERO)
	assert_int(n).is_equal(1)  # 신라 기병 (33: 오죽헌 용꿈은 원 장면)


## 친 뒤 번쩍임·남는 자리가 끝난 틱에도 한 번 더 그려 바닥 번짐·테를 지우고, 그 뒤로는 안 그린다.
func test_the_floor_blot_is_wiped_when_it_ends() -> void:
	for linger: float in [0.0, 0.3]:
		var hz := _host()
		var d := _data()
		d.linger_time = linger
		hz.setup([d] as Array[StageHazardData])
		var ea := hz.get_child(0) as BattleEvent
		ea.set_physics_process(false)
		ea.spots = PackedVector2Array([Vector2.ZERO])
		ea.strike()
		await get_tree().process_frame
		await get_tree().process_frame
		var n := [0, 0]
		ea.draw.connect(func() -> void: n[0] += 1)
		ea.rim.draw.connect(func() -> void: n[1] += 1)
		ea._physics_process(d.flash_time + linger + 0.1)  # 이 틱에 끝난다
		await get_tree().process_frame
		await get_tree().process_frame
		assert_array(n).is_equal([1, 1])
		ea._physics_process(0.1)
		await get_tree().process_frame
		await get_tree().process_frame
		assert_array(n).is_equal([1, 1])
		hz.free()
