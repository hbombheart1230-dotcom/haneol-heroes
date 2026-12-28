extends GdUnitTestSuite
## 전장 사건의 바닥 그림 (EventArt·EventSlide, 31): 셋 다 그림이 있고, 자리 = 맞는 자리, 예고 → 온 힘 → 꼬리부터 걷힘, 판정은 그대로.

const NAMES := ["manchuria_blizzard", "four_avalanche", "myeongnyang_whirlpool", "mukpodo_ink_pool"]


func after_test() -> void:
	GameTime.clock = Callable()
	for n in get_children():
		if n is StageHazards:
			n.free()


func _data(id: String) -> BattleEventData:
	return load("res://data/stages/hazards/%s.tres" % id) as BattleEventData


func _event(id: String) -> BattleEvent:
	var hz := StageHazards.new()
	add_child(hz)
	hz.setup([_data(id)] as Array[StageHazardData])
	var ev := hz.get_child(0) as BattleEvent
	ev.set_physics_process(false)
	return ev


func test_each_event_has_its_own_picture_and_warms_it() -> void:
	var seen := {}
	for id: String in NAMES:
		var d := _data(id)
		assert_object(d.art).is_not_null()
		assert_object(d.art.palette).is_not_null()
		assert_int(d.shape).is_not_equal(BattleEventData.Shape.LINE)  # 줄의 그림은 없다
		seen[d.art.shader()] = true
		assert_array(FxWarmup.collect([d])["flow"]).contains([d.art.shader()])
	assert_int(seen.size()).is_equal(4)
	assert_object(_data("four_avalanche").art.slide).is_not_null()
	assert_array(FxWarmup.collect([_data("four_avalanche")])["flow"]).contains([SnowBalls.SHADER])


func test_picture_covers_the_hit_area() -> void:
	assert_vector(EventArt.half_of(_data("manchuria_blizzard"))).is_equal(Vector2(395, 235))
	assert_vector(EventArt.half_of(_data("four_avalanche"))).is_equal(Vector2(320, 100))
	assert_vector(EventArt.half_of(_data("myeongnyang_whirlpool"))).is_equal(Vector2(170, 170))


## 눈보라: 미는 자리와 그림이 같은 타원이고, 바람이 돌면 둘 다 같이 돈다. 네모의 모서리는 없다.
func test_blizzard_push_and_picture_turn_together() -> void:
	var ev := _event("manchuria_blizzard")
	var d := ev.data
	assert_int(d.shape).is_equal(BattleEventData.Shape.ELLIPSE)
	assert_float(PI * 0.25 * d.area_size.x * d.area_size.y).is_equal_approx(700.0 * 420.0, 3000.0)  # 넓이는 네모일 때와 같다
	var h := EventArt.half_of(d)
	for deg: float in [0.0, 35.0, 90.0, 200.0]:
		ev.begin_warn()
		ev.angle = deg_to_rad(deg)
		ev.art.begin()
		var c := ev.spots[0]
		var way := (ev.art.material as ShaderMaterial).get_shader_parameter("way") as Vector2
		assert_vector(way).is_equal_approx(EventField.drift(d, c, ev.angle, c, Vector2.ZERO).normalized(), Vector2.ONE * 0.001)  # 그림의 바람 = 미는 쪽
		for k: Array in [[Vector2(0.98, 0), true], [Vector2(-0.98, 0), true], [Vector2(0, 0.98), true], [Vector2(1.02, 0), false], [Vector2(0, 1.02), false], [Vector2(0.8, 0.8), false], [Vector2(-0.8, 0.8), false]]:
			var q := (k[0] as Vector2) * h
			var p := c + way * q.x + way.orthogonal() * q.y
			assert_bool(EventPlan.covers(d, c, ev.angle, p, 0.0)).override_failure_message("각 %d 자리 %s" % [deg, k[0]]).is_equal(k[1])


## 눈사태: 맞는 자리의 모서리는 그림처럼 둥글다 — 눈이 없는 모서리에서는 안 맞고, 눈 안에서는 맞는다. 피해·때·크기는 그대로.
func test_avalanche_corners_are_cut_like_the_picture() -> void:
	var ev := _event("four_avalanche")
	var d := ev.data
	ev.begin_warn()
	assert_float(float((ev.art.material as ShaderMaterial).get_shader_parameter("corner"))).is_equal(d.corner)  # 그림과 같은 값
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for k: Array in [[Vector2(316, 96), false], [Vector2(300, 80), false], [Vector2(290, 70), true], [Vector2(316, 0), true], [Vector2(0, 96), true], [Vector2(235, 96), true], [Vector2(324, 0), false], [Vector2(0, 104), false]]:
				var p := ev.spots[0] + (k[0] as Vector2) * Vector2(sx, sy)
				assert_bool(EventPlan.covers(d, ev.spots[0], 0.0, p, 0.0)).override_failure_message("자리 %s" % [p - ev.spots[0]]).is_equal(k[1])
	assert_bool(EventPlan.covers(d, Vector2.ZERO, 0.0, Vector2(300, 80), 20.0)).is_true()  # 몸이 걸치면 맞음
	assert_vector(d.area_size).is_equal(Vector2(640, 200))
	assert_int(d.hero_damage).is_equal(10)
	assert_int(d.enemy_damage).is_equal(60)
	assert_float(d.warn_time).is_equal(1.5)


## 부는 동안 타원 안의 영웅만 바람 쪽으로 밀린다 (세기는 그대로 110).
func test_blizzard_pushes_only_inside_the_ellipse() -> void:
	var ev := _event("manchuria_blizzard")
	assert_vector(ev.data.linger_wind).is_equal(Vector2(110, 0))
	assert_float(ev.data.linger_time).is_equal(4.5)
	var hero: Player = auto_free(Player.new())
	var hp := Health.new()
	hp.name = "Health"
	hero.add_child(hp)
	add_child(hero)
	hero.set_physics_process(false)
	ev.host.player = hero
	var spots := PackedVector2Array([Vector2.ZERO])
	hero.global_position = Vector2(320, 200)  # 예전 네모의 모서리: 이제 밖
	assert_int(EventField.apply(ev.data, spots, 0.0, ev.host, 0.1).y).is_equal(0)
	hero.global_position = Vector2(0, 380)  # 바람이 아래로 불면 긴 쪽 안
	assert_int(EventField.apply(ev.data, spots, 0.0, ev.host, 0.1).y).is_equal(0)
	assert_int(EventField.apply(ev.data, spots, PI * 0.5, ev.host, 0.1).y).is_equal(1)
	assert_float(hero.cc_guard.pull_dir().y).is_greater(0.9)


## 예고부터 끝까지: 보임 → 친 뒤 남는 동안 온 힘 → 꼬리부터 걷혀 사라짐. 치기 전에 접히면 바로 없음.
func test_picture_lives_from_warning_to_the_cleared_tail() -> void:
	for id: String in NAMES:
		var ev := _event(id)
		assert_object(ev.art).is_not_null()
		assert_bool(ev.art.visible).is_false()
		ev.begin_warn()
		ev.clock.warn = ev.data.warn_time
		ev.art._process(0.01)
		assert_bool(ev.art.visible).is_true()
		var m := ev.art.material as ShaderMaterial
		assert_float(float(m.get_shader_parameter("grow"))).is_less(0.1)
		ev.clock.warn = -1.0
		ev.strike()
		ev.art._process(0.01)
		assert_float(float(m.get_shader_parameter("hit"))).is_equal(1.0)
		if ev.data.linger_time > 0.0:
			ev.art._process(1.0)
			assert_float(float(m.get_shader_parameter("gone"))).is_equal(0.0)  # 끄는 동안은 그대로
		ev._linger = 0.0
		ev.art.after = EventArt.life(ev.data.art) - 0.05
		ev.art._process(0.01)
		assert_float(float(m.get_shader_parameter("gone"))).is_greater(0.8)
		ev.art._process(0.1)
		assert_bool(ev.art.visible).is_false()
		ev.begin_warn()
		ev.clock.warn = -1.0  # 치지 않고 접힘
		ev.art._process(0.01)
		assert_bool(ev.art.visible).is_false()


## 눈의 앞 끝은 칠 때 맞는 띠의 아래 끝에 닿는다. 눈덩이는 옆 끝을 넘지 않는다.
func test_snow_reaches_the_far_edge_at_the_strike() -> void:
	var a := _data("four_avalanche").art
	assert_float(EventSlide.fell(a, a.fall_time)).is_equal(0.0)
	assert_float(EventSlide.fell(a, 0.0)).is_equal(1.0)
	var s := EventSlide.make(a, Vector2.ZERO, Vector2(320, 100))
	add_child(auto_free(s))
	s.fall(0.0)
	for b in s._big:
		assert_float(absf(s._spot(b).x) + b.z).is_less_equal(320.01)
		assert_float(s._spot(b).y + b.z).is_less_equal(100.01)


func test_no_picture_in_sims() -> void:
	GameTime.clock = func() -> float: return 0.0
	var ev := _event("manchuria_blizzard")
	assert_object(ev.art).is_null()
	ev.begin_warn()
	ev.strike()
	assert_int(ev.strikes).is_equal(1)


## 튄 눈 조각도 옆과 아래로 맞는 띠를 넘지 않고, 떨어져 놓인다.
func test_smashed_snow_stays_inside_the_band() -> void:
	var s := EventSlide.make(_data("four_avalanche").art, Vector2.ZERO, Vector2(320, 100))
	add_child(auto_free(s))
	s.set_process(false)
	s.strike()
	assert_int(s.bits.size()).is_greater(20)
	for i in 100:
		s._process(1.0 / 60.0)
		for b in s.bits:
			if not b.mist:
				assert_float(absf(b.at.x) + b.r).is_less_equal(320.01)
				assert_float(b.at.y + b.r).is_less_equal(100.01)
	for b in s.bits:
		assert_float(b.h).is_equal(0.0)


## 덩이는 구르며 커지고, 위에서 떨어져 들어와 땅에 닿은 채 멈춘다. 돈 만큼 = 간 만큼. 걷힘은 위부터.
func test_boulders_grow_as_they_roll() -> void:
	var a := _data("four_avalanche").art
	var s: EventSlide = auto_free(EventSlide.make(a, Vector2.ZERO, Vector2(320, 100)))
	assert_int(s._big.size()).is_equal(a.big + a.mid)
	for b in s._big:
		var all := EventSlide.rolled(a, b, 0.0)
		assert_float(all).is_equal_approx(a.run_up + b.y, 0.01)
		assert_float(EventSlide.rolled(a, b, a.roll_time)).is_equal(0.0)
		assert_float(EventSlide.grown(a, b, 0.0)).is_less(EventSlide.grown(a, b, all * 0.5))
		assert_float(EventSlide.grown(a, b, all)).is_equal_approx(b.z, 0.01)
		assert_float(EventSlide.lift(a, b, 0.0)).is_equal(a.drop_px)
		assert_float(EventSlide.lift(a, b, a.run_up)).is_equal_approx(0.0, 0.01)
		assert_float(EventSlide.lift(a, b, all)).is_equal_approx(0.0, 0.01)
	assert_float(EventSlide.tail_px(a, 200.0, a.stay_time)).is_equal(0.0)
	assert_float(EventSlide.tail_px(a, 200.0, a.stay_time + a.clear_time)).is_greater(200.0)


## 구르는 덩이의 셰이더는 4군 눈사태가 나오는 판에서만 데운다.
func test_the_rolling_snow_is_warmed_only_where_it_falls() -> void:
	assert_bool(FxWarmup.collect([_data("four_avalanche")])["flow"].has(SnowRollMesh.SHADER)).is_true()
	assert_bool(FxWarmup.collect([_data("manchuria_blizzard")])["flow"].has(SnowRollMesh.SHADER)).is_false()


## 먹물 웅덩이 (33): 예고 동안은 붓 고리(붉게)만, 친 뒤 미끄러지는 동안 그림이 온전히 남는다.
func test_the_ink_pool_shows_only_after_it_lands() -> void:
	var d := _data("mukpodo_ink_pool")
	assert_bool(d.art.after_only()).is_true()
	assert_float(d.linger_time).is_greater(0.0)
	assert_object(d.strike_vfx).is_null()  # 사임당의 보라 먹꽃을 빌리지 않는다
	var red := TelegraphStyleData.default().seal_dull
	for id: String in ["mukpodo_ink_pool", "yodong_rockfall", "bamboo_fall"]:  # 붉은 테 = 나도 맞는다, 먹 속 = 끌어들여 써먹는 것
		assert_that(_data(id).rim_color()).is_equal(red)
		assert_that(_data(id).tell_color()).is_not_equal(red)
	assert_that(_data("four_hwacha").rim_color()).is_equal(_data("four_hwacha").tell_color())
	var ev := _event("mukpodo_ink_pool")
	ev.begin_warn()
	var m := ev.art.material as ShaderMaterial
	assert_float(float(m.get_shader_parameter("hit"))).is_equal(0.0)
	ev.strike()
	ev.art._process(0.1)
	assert_float(float(m.get_shader_parameter("hit"))).is_equal(1.0)
	assert_float(float(m.get_shader_parameter("gone"))).is_equal(0.0)
