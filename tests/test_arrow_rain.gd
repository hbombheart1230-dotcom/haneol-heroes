extends GdUnitTestSuite
## 요동 화살 비 (33 → 36): 차례 띠가 화면을 위 → 아래로 빈틈없이 나눔, 화살마다 판정 획이 그 자리에 닿는 때에 꽂힘, 졸병마다 화살 하나가 쓰러지는 때에,
## 궁수 셋이 저마다 다른 때에 메김·당김·놓음, 꽂힌 자리는 화면이 움직여도 제자리.

const EVENT := preload("res://data/stages/setpieces/yodong_sukgun.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HERO := preload("res://data/heroes/gwanggaeto.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const SIZE := Vector2(660, 1174)


func after_test() -> void:
	for n in get_children():
		if n is StageHazards:
			n.free()


func _scene() -> ArrowRainSceneData:
	return EVENT.show.scene as ArrowRainSceneData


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
	assert_float(EVENT.fill_alpha.y).is_equal(0.0)  # 옛 바닥 번짐(옅은 원) 없음
	assert_object(EVENT.strike_vfx).is_null()  # 옛 흰 불똥 없음
	var d := _scene()
	assert_object(EVENT.sweep).is_not_null()
	assert_int(EVENT.sweep.strokes.size()).is_equal(1)
	assert_vector(EVENT.sweep.fell_dir).is_equal(Vector2(0, 1))
	assert_float(EVENT.commander_scale).is_equal(0.5)
	assert_bool(EVENT.show.body_under).override_failure_message("꽂힌 화살·궁수는 몸과 붉은 예고 아래").is_true()
	assert_int(d.warm_textures().size()).is_equal(4)
	assert_float(d.buried).is_less(1.0)  # 꽂힌 뒤 촉은 묻힘
	for i in range(1, d.volleys.size()):
		assert_int(d.volleys[i]).override_failure_message("뒤 차례일수록 빽빽").is_greater(d.volleys[i - 1])
	var last := EVENT.sweep.strokes[0].to_u + d.jitter
	assert_float(d.after).override_failure_message("마지막 화살이 걷힌 뒤 끝난다").is_greater_equal(last + d.stuck_life - 0.05)


func test_bands_tile_the_screen_and_volleys_land_in_order_with_the_stroke() -> void:
	var d := _scene()
	var s := EVENT.sweep.strokes[0]
	var last_hi := -d.margin
	var last_u := -INF
	for k in d.volleys.size():
		var b := ArrowRainPlan.band(d, k)
		assert_float(b.x).is_equal_approx(last_hi, 0.0001)
		last_hi = b.y
		var u := ArrowRainPlan.volley_u(d, s, k, SIZE)
		assert_float(u).override_failure_message("차례 %d: 앞 차례보다 늦게" % k).is_greater(last_u)
		assert_float(u).is_between(s.from_u, s.to_u)
		last_u = u
	assert_float(last_hi).is_equal_approx(1.0 + d.margin, 0.0001)
	assert_float(EVENT.warn_time + s.from_u).override_failure_message("첫 차례는 예고 안에서").is_greater(0.0)


func test_arrows_come_in_clumps_of_three_sizes_and_leave_no_empty_corner() -> void:
	var d := _scene()
	var a := ArrowRainPlan.arrows(d)
	var land: PackedVector2Array = a["land"]
	var total := 0
	for n in d.volleys:
		total += n
	assert_int(land.size()).is_equal(total)
	var leans := {}
	var thick := 0
	var thin := 0
	var cells := {}
	for i in total:
		leans[snappedf(a["lean"][i], 0.0001)] = true
		var b := ArrowRainPlan.band(d, a["volley"][i])
		assert_float(land[i].y).is_between(b.x, b.y)
		assert_float(rad_to_deg(a["lean"][i])).is_between(8.0, 36.0)  # 모두 궁수 쪽에서
		thick += 1 if a["length"][i] > d.arrow_len.y else 0
		thin += 1 if a["length"][i] < d.arrow_len.x else 0
		if Rect2(0, 0, 1, 1).has_point(land[i]):
			cells[Vector2i(land[i] * Vector2(4, 6))] = true
	assert_int(leans.size()).is_greater(total * 9 / 10)
	assert_int(thick).is_greater(total / 20)
	assert_int(thin).is_greater(total / 8)
	assert_int(cells.size()).override_failure_message("빈 구석: %s" % [cells.keys()]).is_equal(24)


## 화살이 닿는 때 = 판정 획이 그 자리에 닿는 때. 졸병마다 화살 하나가 그 졸병이 쓰러지는 때에.
func test_arrows_land_when_the_sweep_kills() -> void:
	var ev := _event()
	var v := ev.host.view_rect()
	var foes: Array[Enemy] = []
	for at: Vector2 in [Vector2(0.3, 0.2), Vector2(0.6, 0.45), Vector2(0.7, 0.75)]:
		foes.append(_soldier(v.position + at * v.size))
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	painter._launch(-EVENT.warn_time)
	assert_int(painter.aims.size()).is_equal(3)
	for e in foes:
		var want := EVENT.sweep.land_u(e.global_position - v.position, v.size)
		assert_float(painter.aims[e.get_instance_id()][1]).is_equal_approx(want, 0.001)
	for i in painter._due.size():
		assert_float(painter._due[i]).is_equal_approx(EVENT.sweep.strokes[0].land_u(painter._land[i] * v.size, v.size), _scene().jitter + 0.001)


## 떠난 화살의 자리는 땅에 박힌다: 영웅이 달려 화면이 움직여도 안 미끄러진다. 영웅·우리 궁수 위로는 안 떨어진다.
func test_stuck_arrows_stay_on_the_ground() -> void:
	var ev := _event()
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	painter._launch(-1.0)
	var was: PackedVector2Array = painter._at.duplicate()
	var o := ev.host.view_rect().position
	ev.host.player.global_position += Vector2(200, 90)
	painter._launch(-0.98)
	var stuck := 0
	for i in was.size():
		if painter._gone[i] == 0 or was[i] == Vector2.INF:
			continue
		stuck += 1
		assert_vector(painter._at[i]).is_equal(was[i])
		assert_float(was[i].distance_to(Vector2.ZERO)).is_greater_equal(_scene().hero_clear)
		assert_bool(painter._on_mate(was[i] - o)).is_false()
	assert_int(stuck).is_greater(60)


func test_archers_draw_and_loose_each_in_their_own_time() -> void:
	var d := _scene()
	var s := EVENT.sweep.strokes[0]
	var times := PackedFloat32Array()
	for k in d.volleys.size():
		times.append(ArrowRainPlan.volley_u(d, s, k, SIZE))
	var row := ArcherRow.new(d.archers, times)
	var starts := {}
	for i in d.archers.spots.size():
		starts[snappedf(row.shots[i][0], 0.001)] = true
		assert_int(row.pose(i, -EVENT.warn_time)[0]).override_failure_message("예고 시작엔 아직 화면 밖").is_equal(-1)
		assert_int(row.pose(i, d.after)[0]).override_failure_message("끝나기 전에 물러난다").is_equal(-1)
		for k in times.size():
			var shot := row.shots[i][k]
			assert_float(shot).is_less(times[k] - 0.3)  # 쏘고 나서 떨어진다
			assert_int(row.pose(i, shot - 0.01)[0]).is_equal(ArcherRow.Pose.FULL)
			assert_int(row.pose(i, shot + 0.01)[0]).is_equal(ArcherRow.Pose.LOOSE)
		# 서 있는 동안 발은 제자리 (놓을 때 살짝 밀리는 것만)
		var u := row.shots[i][0] - 0.3
		while u < row.shots[i][-1] + 0.4:
			assert_float(absf(row.pose(i, u)[1])).is_less_equal(d.archers.kick)
			u += 0.02
	assert_int(starts.size()).is_equal(d.archers.spots.size())
	var seen := {}
	for i in d.archers.spots.size():
		seen[row.pose(i, row.shots[0][1] - 0.05)[0]] = true
	assert_int(seen.size()).override_failure_message("모두 같은 자세").is_greater(1)


## 장면이 끝까지 그려지고 쉰다.
func test_scene_draws_to_the_end_and_rests() -> void:
	var ev := _event()
	ev.begin_warn()
	var show := ev.show_node
	for u: float in [-2.2, -1.5, -0.6]:
		ev.clock.warn = -u
		show._physics_process(0.0)
		var before: int = show.draws
		await get_tree().process_frame
		await get_tree().process_frame
		assert_int(show.draws).override_failure_message("u %.1f" % u).is_greater(before)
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


## 영웅이 달린 뒤에 떨어지는 화살도 우리 궁수(땅에 서 있다) 위로는 안 온다.
func test_arrows_spare_the_archers_while_the_hero_runs() -> void:
	var ev := _event()
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	painter._launch(-EVENT.warn_time)
	var stand := ev.host.view_rect().position
	ev.host.player.global_position += Vector2(-90, -160)
	painter._launch(0.3)
	var stuck := 0
	for at: Vector2 in painter._at:
		if at != Vector2.INF:
			stuck += 1
			assert_bool(painter._on_mate(at - stand)).is_false()
	assert_int(stuck).is_greater(100)


## 쓸기가 지나간 뒤에 막 들어온 졸병에게도 한 대: 화면 밖에서는 들고 있다가 (안 그린다), 들어와 쓰러지면 곧 닿는다.
func test_late_comer_gets_his_shot() -> void:
	var ev := _event()
	var v := ev.host.view_rect()
	var foe := _soldier(v.position + v.size * Vector2(0.3, 0.1) - Vector2(v.size.x * 0.3 + 40.0, 0.0))
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	painter._launch(-0.12)
	var id := foe.get_instance_id()
	assert_bool(painter.aims[id][3]).is_true()
	foe.global_position.x = v.position.x + 5.0
	ev.sweep.tick(-0.1)
	assert_bool(foe.health.is_alive()).is_false()
	painter._launch(-0.1)
	assert_bool(painter.aims[id][3]).is_false()
	assert_float(painter.aims[id][1]).is_equal_approx(-0.02, 0.001)


## 궁수도 큰 소품 꼭대기에 서지 않는다: 옆으로 비키고, 다른 궁수는 그대로.
func test_archers_step_off_prop_tops() -> void:
	var row := ArcherRow.new((EVENT.show.scene as ArrowRainSceneData).archers, PackedFloat32Array([-0.5]))
	var at := row.foot(2, SIZE)
	var props: Array[Rect2] = [Rect2(at.x - 60, at.y - 10, 120, 100)]
	row.clear_tops(props, SIZE)
	for i in row.d.spots.size():
		assert_bool(PropOccluders.on_top(row.foot(i, SIZE), props[0])).is_false()
		assert_float(row.foot(i, SIZE).x).is_between(30.0, SIZE.x - 30.0)
	assert_float(row.shift[0]).is_equal(0.0)
	assert_float(row.shift[2]).is_not_equal(0.0)
