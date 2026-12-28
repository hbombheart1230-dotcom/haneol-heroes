extends GdUnitTestSuite
## 전장 사건은 무엇이 와서 맞았는지 보인다 (36): 화살은 띠 전체에 치는 틀 전에 꽂히고, 먹은 그 틀에 원을 채우고, 사지 돌파의 장작은 원의 1.1배 안.

const LANES := ["yodong_wall_volley", "four_hwacha"]


func after_test() -> void:
	Feedback.instance = null


func _data(id: String) -> BattleEventData:
	return load("res://data/stages/hazards/%s.tres" % id) as BattleEventData


func _event(id: String) -> BattleEvent:
	var f := Feedback.new()
	f.fx = FxLayer.new()
	f.add_child(f.fx)
	add_child(auto_free(f))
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


## 징 돌격: 치는 틀에 첫째가 영웅 자리, 예고가 시작될 땐 저마다 다른 걸음·크기.
func test_gong_runners_pass_the_hero_when_it_strikes() -> void:
	var ev := _event("silla_gong_charge")
	var d := ev.data.run
	assert_int(d.men.size()).is_between(3, 5)
	assert_vector(EventRunFx.place(d, Vector2(50, 60), Vector2.DOWN, 65.0, 0, 0.0)).is_equal(Vector2(50, 60))
	var pace := {}
	for i in d.men.size():
		pace[d.men[i].z] = true
		var at := EventRunFx.place(d, Vector2.ZERO, Vector2.DOWN, ev.data.half_width, i, 0.0)
		assert_float(absf(at.x)).is_less(ev.data.half_width)
	assert_int(pace.size()).is_equal(d.men.size())
	assert_float(d.speed).override_failure_message("때려 잡는 적과 헷갈리지 않게 훨씬 빨리").is_greater(d.who.move_speed * 3.0)


## 디딘 발은 땅에 박힌다: 몸이 나간 만큼 발은 뒤로 (한 칸 안에서도).
func test_runner_feet_stay_on_the_ground() -> void:
	var d := (_data("silla_gong_charge")).run
	var plant := NAN
	for s in range(0, int(d.planted)):
		var g := EventRunFx.gait(d, s)
		assert_int(g[3]).is_equal(0)
		if is_nan(plant):
			plant = s + float(g[1])
		assert_float(s + float(g[1])).is_equal_approx(plant, 0.01)
	assert_float(EventRunFx.gait(d, d.planted + d.flight * 0.5)[2]).is_equal_approx(1.0, 0.01)
	assert_int(EventRunFx.gait(d, d.planted + d.flight + 1.0)[0]).is_equal(4)


func test_runners_are_not_enemies_and_leave() -> void:
	var ev := _event("silla_gong_charge")
	ev.begin_warn()
	ev.clock.warn = 0.4
	ev.run._process(0.016)
	assert_bool(ev.run.visible).is_true()
	assert_int(get_tree().get_nodes_in_group(Enemy.GROUP).size()).is_equal(0)
	ev.clock.warn = -1.0
	ev.strike()
	assert_vector(ev.run._bodies[0].position - ev.run.d.who.sprite_offset * ev.run.d.who.art_scale).is_equal_approx(ev.run._mid, Vector2(1, 12))
	for i in 200:
		ev.run._process(0.016)
	assert_bool(ev.run.visible).is_false()


func test_runners_fold_with_the_event() -> void:
	var ev := _event("silla_gong_charge")
	ev.begin_warn()
	ev.clock.warn = 0.4
	ev.run._process(0.016)
	ev.clock.warn = -1.0
	ev.run._process(0.016)
	assert_bool(ev.run.visible).is_false()


## 허공에서 나타나지 않는다: 16:9, 긴 20:9, 영웅이 화면 아래쪽(지도 끝)에 서도 모두 화면 밖에서 시작.
func test_runners_start_outside_any_screen() -> void:
	var d := _data("silla_gong_charge").run
	for view: Rect2 in [Rect2(-330, -587, 660, 1174), Rect2(-330, -734, 660, 1468), Rect2(-330, -1084, 660, 1468)]:
		for deg: float in [65.0, 90.0, 115.0]:
			var way := Vector2.from_angle(deg_to_rad(deg))
			for i in d.men.size():
				var k := EventRunFx.hurry(d, Vector2.ZERO, way, 65.0, i, view)
				assert_float(k).is_between(1.0, 2.0)
				assert_bool(view.has_point(EventRunFx.place(d, Vector2.ZERO, way, 65.0, i, -d.lead, k))).override_failure_message("%s %d도 %d째" % [view, deg, i]).is_false()


func test_arrows_are_taken_back_when_the_event_is_removed() -> void:
	var ev := _event("four_hwacha")
	var n := _arrows(ev)
	ev.begin_warn()
	ev.clock.warn = 0.05
	ev.volley._process(0.0)
	assert_int(n._fallen.size()).is_greater(0)
	ev.host.remove_child(ev)
	assert_int(n._fallen.size()).is_equal(0)
	ev.free()


## 화차 불은 도장처럼 줄 서지 않는다: 흩는 값이 있으면 가닥의 자리·키·솟는 때가 다 다르고, 맞는 띠 안이다. 안 적은 불은 그대로.
func test_hwacha_fire_is_scattered_inside_the_lane() -> void:
	var d := _data("four_hwacha")
	var r := d.half_width * EventVolley.FLARE
	var n := auto_free(StageFlareFx.make(d.flare, r, EventVolley.places(d, Vector2.ZERO, PI * 0.5))) as StageFlareFx
	var high := {}
	for f: Array in n._all:
		assert_float(absf((f[0] * r + f[9]).x)).is_less(d.half_width)
		high[snappedf(f[1], 0.01)] = true
		assert_float(f[10]).is_greater(0.1)
	assert_int(high.size()).is_greater(n._all.size() / 3)
	var l0 := d.flare.layers[0] as FlareTonguesData
	var spots := {}
	for i in 12:  # 같은 가닥 하나를 거듭 흩으면 자리·키·때가 다 달라진다
		var f: Array = [Vector2.ZERO, 1.0, 1.0, 0.0, 0.0, 0.5]
		StageFlareFx.scatter(f, l0)
		assert_float(f[4]).is_between(0.0, l0.loose.w)
		assert_float(f[5] - f[4]).is_equal_approx(0.5, 0.001)
		spots[[f[0], f[1], f[4]]] = true
	assert_int(spots.size()).is_greater(10)
	for p in ["arrow_flare", "shell_flare", "shell_flare_deck", "shell_flare_row"]:
		for l: FlareTonguesData in (load("res://data/vfx/stage/%s.tres" % p) as StageFlareData).layers:
			assert_that(l.loose).is_equal(Vector4.ZERO)
			assert_float(l.root_cut).is_equal(0.02)
