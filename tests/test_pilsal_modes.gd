extends GdUnitTestSuite
## 필살 답이 어려움·지옥에서 달라지는 것 (33, 메인 12-28): 갈다합 · 오이당 · 모용희 · 오시와케. 보통은 전과 같은 자료 그대로다.

const IDS := ["galdahap_still", "oidang_spit", "murongxi_seals", "oshiwake_fire_arrow"]


func _d(id: String, mode: int) -> PilsalAnswerData:
	return (load("res://data/combat/pilsal_answer/%s.tres" % id) as PilsalAnswerData).at_mode(mode)


func _hero_and_boss(mode: int, foe: String, at: Vector2) -> Array:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.set_physics_process(false)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = p
	add_child(sp)
	sp.set_physics_process(false)
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % foe), at)
	e.set_physics_process(false)
	e.difficulty_mode = mode
	return [p, sp, e]


func test_normal_is_the_very_same_data() -> void:
	for id: String in IDS:
		var d := load("res://data/combat/pilsal_answer/%s.tres" % id) as PilsalAnswerData
		assert_object(d.at_mode(0)).is_same(d)
		assert_object(d.at_mode(2)).is_same(d.at_mode(2))
		assert_float(d.gaze_time).is_equal(0.0)
		assert_int(d.slip_nth).is_equal(-1)
		assert_bool(d.fake_seal).is_false()
		assert_int(d.dud_shots.size()).is_equal(0)
	for id: String in ["murongxi_seals", "oshiwake_fire_arrow"]:  # 이 둘은 어려움도 그대로
		assert_object(_d(id, 1)).is_same(_d(id, 0))


## 바꾸는 칸 이름이 틀리면 조용히 아무 일도 없다: 모두 있는 칸이고 값이 정말 들어갔는지.
func test_every_changed_field_exists_and_lands() -> void:
	for id: String in IDS:
		var d := _d(id, 0)
		for mode in [1, 2]:
			var over: Dictionary = d.hard_set if mode == 1 else d.hell_set
			for k: StringName in over:
				assert_bool(k in d).override_failure_message("%s %s" % [id, k]).is_true()
				assert_that(d.at_mode(mode).get(k)).override_failure_message("%s %s" % [id, k]).is_equal(over[k])


func test_the_boss_reads_its_own_mode() -> void:
	var e: Enemy = _hero_and_boss(2, "silla_relief_chief", Vector2(0, -260))[2]
	assert_int(BossPilsalAnswer.data_of(e).count).is_equal(5)
	e.difficulty_mode = 0
	assert_int(BossPilsalAnswer.data_of(e).count).is_equal(4)


## 갈다합: 더 오래 참되 한 번 들켜도 다시 할 틈. 눈길은 창이 열리고 1초 안에 한 번 지나가고, 셈은 건드리지 않는다.
func test_still_is_longer_and_the_gaze_passes_early() -> void:
	for mode in [1, 2]:
		var d := _d("galdahap_still", mode)
		assert_float(d.still_sec).is_equal(1.8)
		assert_float(d.time - d.still_from - d.still_sec).is_greater(0.9)
	assert_float(_d("galdahap_still", 1).gaze_time).is_equal(0.0)
	var g := _d("galdahap_still", 2)
	assert_float(g.gaze_at + g.gaze_time).is_less(1.0)
	assert_float(PilsalGaze.at(g.gaze_at + g.gaze_time * 0.5, g)).is_equal_approx(0.5, 0.01)
	assert_float(PilsalGaze.at(g.gaze_at - 0.05, g)).is_equal(-1.0)
	assert_float(PilsalGaze.at(1.0, g)).is_equal(-1.0)


## 오이당: 받는 때 0.5초 아래로는 안 줄고, 마지막 침도 창 안에. 지옥에서 밀리는 것은 둘째뿐, 떨어지기 1.2초 전에 멈춘다.
func test_spit_slips_once_and_stops_in_time() -> void:
	for mode in 3:
		var d := _d("oidang_spit", mode)
		assert_float(d.lob_early).is_greater_equal(0.5)
		assert_float(d.shot_first + d.shot_every * (d.count - 1) + d.lob_flight).is_less(d.time)
	assert_int(_d("oidang_spit", 1).slip_nth).is_equal(-1)
	var d := _d("oidang_spit", 2)
	assert_int(d.slip_nth).is_equal(1)
	assert_float(d.slip_stop).is_greater_equal(1.2)
	assert_float(d.slip_stop + d.slip_time).is_less(d.lob_flight)
	var a := Vector2(10, 20)
	var b := Vector2(160, 20)
	assert_vector(PilsalLobAnswer.drift(a, b, d.lob_flight, d)).is_equal(a)
	assert_vector(PilsalLobAnswer.drift(a, b, d.slip_stop, d)).is_equal(b)
	assert_vector(PilsalLobAnswer.drift(a, b, 0.0, d)).is_equal(b)


## 밀려 간 자리도 처음 자리의 규칙 그대로: 화면 안, 영웅에게서 너무 가깝지 않게, 대장 앞 거리는 그대로.
func test_the_slipped_spot_keeps_the_spot_rules() -> void:
	var d := _d("oidang_spit", 2)
	var moved := 0
	var whole := 0
	var all := 0
	for x in range(-240, 241, 80):
		for y in range(0, 241, 80):
			var hero := Vector2(x, y)
			var r := Rect2(hero + Vector2(-276, -352), Vector2(552, 681))  # 영웅을 따라가는 화면 안쪽
			var at := PilsalLobAnswer.spot(Vector2.ZERO, hero, 1, r, d)
			if at.distance_to(hero) < d.lob_px * 0.8:
				continue
			for q in PilsalLobAnswer.slips(at, hero, r, d):
				moved += 1
				assert_float(q.y).is_greater_equal(at.y - 0.1)
				assert_bool(r.grow(0.1).has_point(q)).is_true()
				assert_float(q.distance_to(hero)).is_greater_equal(d.lob_px * 0.8)
				assert_float(q.distance_to(at)).is_between(d.slip_px * 0.59, d.slip_px + 0.1)
			assert_int(PilsalLobAnswer.slips(at, hero, r, d).size()).override_failure_message(str(hero)).is_greater(0)
			var first := PilsalLobAnswer.slips(at, hero, r, d)[0]
			whole += int(absf(first.x - hero.x) <= 276.0 - PilsalLobAnswer.SLIP_INSET + 0.1)
			all += 1
	assert_int(moved).is_greater(0)
	assert_int(whole).is_equal(all)  # 바닥 자국이 화면 옆 끝에 잘리지 않는다


## 모용희: 영웅은 첫 도장 곁, 맞은편이 가장 먼 자리 — 거기 가짜가 서고 진짜는 옆에 더 가깝게. 설 수 있는 데가 없으면 가짜를 안 세운다.
func test_the_real_seal_is_nearer_than_the_fake_one() -> void:
	var d := _d("murongxi_seals", 2)
	var ring := func(dir: Vector2) -> Vector2: return dir.normalized() * d.min_boss_px
	for deg in range(0, 360, 20):
		for off: Vector2 in [Vector2.ZERO, Vector2(90, 0), Vector2(0, -90)]:
			var first := Vector2.from_angle(deg_to_rad(deg)) * d.min_boss_px
			var hero := first + off
			var real := PilsalFakeSeal.split(-first, Vector2.ZERO, hero, d, ring)
			assert_bool(real.is_finite()).override_failure_message("%d도 %s" % [deg, off]).is_true()
			assert_float((-first).distance_to(hero)).is_greater_equal(real.distance_to(hero) + d.fake_farther)
			assert_float(real.distance_to(-first)).is_greater_equal(PilsalFakeSeal.APART)
	assert_bool(PilsalFakeSeal.split(Vector2(400, 0), Vector2.ZERO, Vector2(-400, 0), d, func(_q: Vector2) -> Vector2: return Vector2.INF).is_finite()).is_false()
	assert_float(PilsalFakeSeal.RISE).is_less(0.3)


## 오시와케: 다섯 가운데 하나만 꺼져 오고, 남는 넷으로 셋을 되받을 수 있다. 마지막 발도 창 안에 닿는다.
func test_one_arrow_of_five_comes_out() -> void:
	var d := _d("oshiwake_fire_arrow", 2)
	assert_int(d.count - 1).is_greater(d.reflect_need(2))
	assert_float(d.shot_first + d.shot_every * (d.count - 1) + 380.0 / d.shot.projectile_speed).is_less(d.time)
	var rig := _hero_and_boss(2, "silla_relief_chief", Vector2(0, -260))
	var e: Enemy = rig[2]
	for turn in 6:
		e.set_meta(BossPilsalAnswer.UNTIL, EnemyAttack.now_sec() + 60.0)
		PilsalReflectAnswer.start(e, d)
		var outs: Array[int] = []
		for i in d.count:
			e.set_meta(BossPilsalAnswer.NEXT_SHOT, 0.0)
			PilsalReflectAnswer._shoot_due(e)
		var shots := e.get_tree().get_nodes_in_group(BossPilsalAnswer.GROUP).filter(func(n: Node) -> bool: return n is EnemyArrow)
		assert_int(shots.size()).is_equal(5)
		for i in shots.size():
			if (shots[i] as Node).has_meta(PilsalReflectAnswer.DUD):
				outs.append(i)
			(shots[i] as Node).free()
		assert_int(outs.size()).is_equal(1)
		assert_bool(outs[0] in [1, 2]).is_true()
		BossPilsalAnswer.clear(e)


## 꺼진 화살은 서서 맞아도 안 다치고, 내달아 받아도 되날아가지 않는다.
func test_the_dead_arrow_neither_hurts_nor_counts() -> void:
	var rig := _hero_and_boss(2, "silla_relief_chief", Vector2(0, -400))
	var p: Player = rig[0]
	var sp: EnemySpawner = rig[1]
	var d := _d("oshiwake_fire_arrow", 2)
	var a := EnemyArrow.new()
	a.direction = Vector2.DOWN
	a.setup(p, p.global_position + Vector2(0, -10), d.shot)
	a.shooter = rig[2]
	a.low_from = d.reflect_min_px
	a.set_meta(BossPilsalAnswer.SHOT, true)
	a.set_meta(PilsalReflectAnswer.DUD, true)
	sp.add_child(a)
	a.set_physics_process(false)
	var hp := p.health.current
	assert_bool(a.step(1.0 / 60.0)).is_false()
	assert_int(p.health.current).is_equal(hp)
	p.request_dash(Vector2.UP)
	var kids := sp.get_child_count()
	assert_bool(a.step(1.0 / 60.0)).is_true()
	assert_int(sp.get_children().filter(func(n: Node) -> bool: return n is ArrowDeflect).size()).is_equal(0)
	assert_int(sp.get_child_count()).is_equal(kids)
	a.free()
