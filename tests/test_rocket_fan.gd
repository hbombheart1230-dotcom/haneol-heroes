extends GdUnitTestSuite
## 경복궁 주화 일제 발사 (33 → 36): 통마다 군사가 심지를 대고, 주화는 판정 부채가 그 자리에 닿는 때에 터지고, 졸병마다 굵은 주화 하나가 쓰러지는 때에,
## 마지막 묶음은 큰 타에 한꺼번에, 연기와 그을음은 장면이 끝나기 전에 걷힌다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HERO := preload("res://data/heroes/sejong.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const EVENT := preload("res://data/stages/setpieces/gyeongbok_juhwa.tres")
const SIZES: Array[Vector2] = [Vector2(660, 1174), Vector2(660, 1467), Vector2(660, 733)]


func after_test() -> void:
	for n in get_children():
		if n is StageHazards:
			n.free()


func _d() -> RocketFanSceneData:
	return EVENT.show.scene as RocketFanSceneData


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


func test_data_is_consistent() -> void:
	var d := _d()
	assert_bool(EVENT.sweep.strokes[0] is SetPieceFan).is_true()
	assert_bool(EVENT.show.body_under).override_failure_message("군사·그을음은 몸과 붉은 예고 아래").is_true()
	assert_int(d.warm_textures().size()).is_equal(4)
	assert_float(EVENT.fill_alpha.y).is_equal(0.0)  # 옛 원 넷 바닥 번짐 없음
	assert_object(EVENT.strike_vfx).is_null()  # 옛 흰 불똥 없음
	assert_float(d.fire_life).override_failure_message("터짐은 짧게, 연기가 잇는다").is_less(d.burst_smoke_life)


## 주화는 판정 부채가 닿는 때에 닿고, 예고가 시작된 뒤에 통에서 떠난다. 마지막 묶음만 큰 타에 함께.
func test_rockets_land_with_the_sweep() -> void:
	var d := _d()
	for size in SIZES:
		var shots := RocketFanPlan.shots(d, EVENT.sweep, size)
		assert_int(shots.size()).is_equal(d.rockets + d.finale)
		for i in shots.size():
			var s := shots[i]
			assert_float(s.land - s.fly).override_failure_message("%d번 %s" % [i, size]).is_greater(-EVENT.warn_time)
			if i < d.rockets:
				assert_float(s.land).is_equal_approx(EVENT.sweep.land_u(s.to, size), 0.001)
			else:
				assert_float(s.land).is_between(d.finale_land.x, d.finale_land.y)
			assert_vector(RocketFanPlan.pos(d, s, 0.0, size)).is_equal_approx(RocketFanPlan.mouth(d, s.from, size), Vector2(1, 1))
			assert_vector(RocketFanPlan.pos(d, s, 1.0, size)).is_equal_approx(s.to, Vector2(1, 1))


func test_rockets_cover_the_screen_and_rise_first() -> void:
	var d := _d()
	var size := SIZES[0]
	var cells := {}
	var from := {}
	for s in RocketFanPlan.shots(d, EVENT.sweep, size):
		cells[Vector2i(s.to / size * Vector2(3, 5))] = true
		from[s.from] = true
		assert_float(RocketFanPlan.pos(d, s, 0.2, size).y).is_less(RocketFanPlan.mouth(d, s.from, size).y)
	assert_int(from.size()).is_equal(d.cases.size())
	assert_int(cells.size()).override_failure_message("빈 구석: %s" % [cells.keys()]).is_greater_equal(10)


func test_every_soldier_gets_a_rocket_when_he_falls() -> void:
	var ev := _event()
	var v := ev.host.view_rect()
	var foes: Array[Enemy] = []
	for at: Vector2 in [Vector2(0.2, 0.2), Vector2(0.6, 0.4), Vector2(0.85, 0.6)]:
		foes.append(_soldier(v.position + at * v.size))
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	painter._launch(-EVENT.warn_time)
	assert_int(painter.aims.size()).is_equal(3)
	foes[0].global_position += Vector2(30, 0)  # 걸어도 따라간다
	painter._launch(-EVENT.warn_time + 0.02)
	for e in foes:
		var s: RocketFanPlan.Shot = painter.aims[e.get_instance_id()]
		assert_float(s.land).is_equal_approx(EVENT.sweep.land_u(e.global_position - v.position, v.size), 0.001)
		assert_vector(s.pin + s.to).is_equal_approx(e.global_position, Vector2(0.1, 0.1))


## 군사는 심지를 대고 → 쏘는 순간 숙이고 → 올려다본다. 끝나기 전에 물러난다.
func test_crew_lights_braces_and_looks_up() -> void:
	var ev := _event()
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	painter.begin()
	for c in _d().cases.size():
		var line: PackedFloat32Array = painter._fires[c]
		assert_int(line.size()).is_greater(3)
		assert_int(painter.pose(c, -EVENT.warn_time)[0]).is_equal(-1)
		assert_int(painter.pose(c, line[0] - 0.05)[0]).is_equal(painter.Pose.LIGHT)
		assert_int(painter.pose(c, line[0] + 0.02)[0]).is_equal(painter.Pose.BRACE)
		assert_int(painter.pose(c, line[-1] + _d().brace + 0.05)[0]).is_equal(painter.Pose.LOOK)
		assert_int(painter.pose(c, _d().after)[0]).is_equal(-1)


## 떠난 주화의 과녁은 땅에 박힌다: 영웅이 달려도 안 미끄러진다.
func test_marks_stay_on_the_ground() -> void:
	var ev := _event()
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	painter._launch(-0.8)
	var was := {}
	for s: RocketFanPlan.Shot in painter.shots:
		if s.pin != Vector2.INF:
			was[s] = s.pin + s.to
	assert_int(was.size()).is_greater(5)
	ev.host.player.global_position += Vector2(200, 90)
	painter._launch(-0.78)
	for s: RocketFanPlan.Shot in was:
		assert_vector(s.pin + s.to).is_equal(was[s])


func test_smoke_and_soot_clear_before_the_scene_ends() -> void:
	var d := _d()
	for size in SIZES:
		for s in RocketFanPlan.shots(d, EVENT.sweep, size):
			assert_float(s.land + maxf(d.soot_life, d.burst_smoke_life)).is_less_equal(d.after)
			assert_float(s.land - s.fly + d.mouth_smoke.y).is_less_equal(d.after)
	assert_float(d.mouth_smoke.y).override_failure_message("금방 걷힌다").is_less(0.8)


func test_scene_draws_to_the_end_and_rests() -> void:
	var ev := _event()
	ev.begin_warn()
	var show := ev.show_node
	show.set_physics_process(false)  # 제 틱이 그린 뒤에 끼어들면 센 수(stamps)가 0으로 돌아간다: 틱은 시험이 직접 부른다
	for u: float in [-1.4, -0.9, -0.4]:
		ev.clock.warn = -u
		show._physics_process(0.0)
		await get_tree().process_frame
		await get_tree().process_frame
		assert_int(show.stamps).override_failure_message("u %.1f" % u).is_greater(3)
	ev.clock.warn = -1.0
	ev.strike()
	for i in 30:
		show._physics_process(0.1)
	assert_bool(show.active()).is_false()


## 큰 타가 지난 뒤 들어온 졸병은 안 쓰러지니 겨누지 않는다.
func test_no_shot_at_soldiers_who_come_after_the_big_hit() -> void:
	var ev := _event()
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	painter._launch(-0.5)
	var v := ev.host.view_rect()
	_soldier(v.position + v.size * Vector2(0.5, 0.4))
	painter._launch(0.4)
	assert_int(painter.aims.size()).is_equal(0)


## 쓸기가 지나간 뒤에 막 들어온 졸병에게도 한 대: 화면 밖에서는 들고 있다가 (안 그린다), 들어와 쓰러지면 곧 닿는다.
func test_late_comer_gets_his_shot() -> void:
	var ev := _event()
	var v := ev.host.view_rect()
	var foe := _soldier(v.position + v.size * Vector2(0.3, 0.6) - Vector2(v.size.x * 0.3 + 40.0, 0.0))
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	painter._launch(-0.12)
	var id := foe.get_instance_id()
	assert_bool(painter.aims[id].skip).is_true()
	foe.global_position.x = v.position.x + 5.0
	ev.sweep.tick(-0.1)
	assert_bool(foe.health.is_alive()).is_false()
	painter._launch(-0.1)
	assert_bool(painter.aims[id].skip).is_false()
	assert_float(painter.aims[id].land).is_equal_approx(-0.02, 0.001)
