extends GdUnitTestSuite
## 전장 사건의 바닥 그림 (EventArt·EventSlide, 31): 셋 다 그림이 있고, 자리 = 맞는 자리, 예고 → 온 힘 → 꼬리부터 걷힘, 판정은 그대로.

const NAMES := ["manchuria_blizzard", "four_avalanche", "myeongnyang_whirlpool"]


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
	assert_int(seen.size()).is_equal(3)
	assert_object(_data("four_avalanche").art.slide).is_not_null()
	assert_array(FxWarmup.collect([_data("four_avalanche")])["flow"]).contains([SnowBalls.SHADER])


func test_picture_covers_the_hit_area() -> void:
	assert_vector(EventArt.half_of(_data("manchuria_blizzard"))).is_equal(Vector2(350, 210))
	assert_vector(EventArt.half_of(_data("four_avalanche"))).is_equal(Vector2(320, 100))
	assert_vector(EventArt.half_of(_data("myeongnyang_whirlpool"))).is_equal(Vector2(170, 170))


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


## 튄 눈 조각도 옆과 아래로 맞는 띠를 넘지 않는다.
func test_smashed_snow_stays_inside_the_band() -> void:
	var s := EventSlide.make(_data("four_avalanche").art, Vector2.ZERO, Vector2(320, 100))
	add_child(auto_free(s))
	s.set_process(false)
	s.strike()
	assert_int(s._balls.bits.size()).is_greater(10)
	for i in 30:
		s._process(1.0 / 60.0)
		for b in s._balls.bits:
			assert_float(absf(b.at.x) + b.r).is_less_equal(320.01)
			assert_float(b.at.y + b.r).is_less_equal(100.01)


## 눈덩이는 큰 것 서넛과 중간, 잔 것이 섞인다 (줄지어 선 솜뭉치가 아니게). 걷힘은 위부터.
func test_snow_lumps_mix_big_and_small() -> void:
	var a := _data("four_avalanche").art
	assert_int(a.big).is_between(3, 4)
	assert_float(a.big_px.x).is_greater(a.small_px.y * 2.5)
	var s: EventSlide = auto_free(EventSlide.make(a, Vector2.ZERO, Vector2(320, 100)))
	assert_int(s._big.filter(func(b: Vector4) -> bool: return b.z >= a.big_px.x).size()).is_equal(a.big)
	assert_float(EventSlide.tail_px(a, 200.0, a.stay_time)).is_equal(0.0)
	assert_float(EventSlide.tail_px(a, 200.0, a.stay_time + a.clear_time)).is_greater(200.0)
