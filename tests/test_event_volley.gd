extends GdUnitTestSuite
## 전장 사건은 무엇이 와서 맞았는지 보인다 (36): 화살은 띠 전체에 치는 틀 전에 꽂히고, 먹은 그 틀에 원을 채우고, 사지 돌파의 장작은 원의 1.1배 안.

const LANES := ["yodong_wall_volley", "four_hwacha"]


func after_test() -> void:
	Feedback.instance = null


func _data(id: String) -> BattleEventData:
	return load("res://data/stages/hazards/%s.tres" % id) as BattleEventData


func _event(id: String) -> BattleEvent:
	var f := Feedback.new()
	f.fx = Node2D.new()
	add_child(auto_free(f))
	f.add_child(f.fx)
	Feedback.instance = f
	var hz := auto_free(StageHazards.new()) as StageHazards
	add_child(hz)
	hz.setup([_data(id)] as Array[StageHazardData])
	var ev := hz.get_child(0) as BattleEvent
	ev.set_physics_process(false)
	return ev


func _arrows(ev: BattleEvent) -> BossHitFx:
	return BossHitFx.seat(ev.data.volley)


## 띠 안 어디에 서도 (영웅 자리도) 화살 뭉치의 원 안이다.
func test_arrows_cover_the_whole_lane() -> void:
	for id: String in LANES:
		var d := _data(id)
		var at := EventVolley.places(d, Vector2.ZERO, 0.0)
		assert_int(at.size()).is_less(d.volley.slots)
		for x in range(-int(d.length * 0.5) + 30, int(d.length * 0.5) - 30, 10):
			var near := INF
			for p in at:
				near = minf(near, absf(p.x - x))
			assert_float(near).override_failure_message("%s: %d" % [id, x]).is_less(d.half_width)


func test_arrows_are_in_the_ground_when_it_strikes() -> void:
	for id: String in LANES:
		var ev := _event(id)
		var n := _arrows(ev)
		ev.begin_warn()
		ev.clock.warn = 1.0
		ev.volley._process(0.0)
		assert_int(n._fallen.size()).is_equal(0)
		ev.clock.warn = BossHitExtra.LEAD * 0.9
		ev.volley._process(0.0)
		var many := EventVolley.places(ev.data, Vector2.ZERO, 0.0).size()
		assert_int(n._fallen.size()).is_equal(many)
		var next := n._shots._next
		ev.clock.warn = -1.0
		ev.strike()
		assert_int(n._shots._next).override_failure_message("칠 때 또 떨어뜨리지 않는다").is_equal(next)
		assert_int(n._fallen.size()).is_equal(0)


func test_arrows_are_taken_back_when_the_event_folds() -> void:
	var ev := _event("yodong_wall_volley")
	var n := _arrows(ev)
	ev.begin_warn()
	ev.clock.warn = 0.05
	ev.volley._process(0.0)
	var slot: int = n._fallen[0][1]
	var mark: Variant = n._fallen[0][3]
	ev.clock.warn = -1.0
	ev.volley._process(0.0)
	assert_int(n._fallen.size()).is_equal(0)
	assert_bool(n._shots.holds(slot, mark)).is_false()


func test_ink_already_fills_the_ring_when_it_strikes() -> void:
	var ev := _event("mukpodo_ink_pool")
	var m := ev.art.material as ShaderMaterial
	ev.begin_warn()
	ev.clock.warn = 0.5
	ev.art._process(0.0)
	assert_float(float(m.get_shader_parameter("hit"))).is_equal(0.0)
	ev.clock.warn = 0.01
	ev.art._process(0.0)
	assert_float(float(m.get_shader_parameter("hit"))).is_equal(1.0)
	ev.clock.warn = -1.0
	ev.strike()
	ev.art._process(0.0)
	assert_float(float(m.get_shader_parameter("since"))).is_greater_equal(EventArt.SPREAD)


## 사지 돌파의 작은 원 (반지름 80): 장작 그림 끝(칠해진 몫 0.97)이 원의 1.1배 안, 커지거나 튀어나가거나 흩어지지 않는다.
func test_shimazu_logs_stay_in_their_circle() -> void:
	var fx := load("res://data/vfx/enemy/shimazu_fx.tres") as EnemyFxSet
	var v := fx.element_set().swap_art(load("res://data/vfx/enemy/shimazu_post.tres") as SkillVfxData)
	var r := 80.0
	assert_float(v.fitted_size(r * fx.boost()) * 0.5 * 0.97).is_less_equal(r * 1.1)
	assert_bool(v.fit_exact and v.fit_uncapped).is_true()
	assert_float(v.piece_pop + v.piece_push + v.piece_scatter).is_equal(0.0)
