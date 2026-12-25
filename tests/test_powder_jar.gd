extends GdUnitTestSuite
## 소다 화약 항아리 (30 간판): 남은 심지 = 남은 때, 치는 순간 땅에 닿아 깨지고 불, 끊기면 불 없이. 그림만 — 공격 자료는 그대로.

const DATA := "res://data/vfx/jar/soda_jar.tres"


func test_fuse_is_the_time_left() -> void:
	assert_float(PowderJarFx.fuse_left(0.0, 118.0)).is_equal(118.0)
	assert_float(PowderJarFx.fuse_left(0.5, 118.0)).is_equal(59.0)
	assert_float(PowderJarFx.fuse_left(1.0, 118.0)).is_equal(0.0)


func test_flies_from_the_hand_and_lands_on_the_strike() -> void:
	assert_float(PowderJarFx.flown(0.2, 0.3)).is_equal(0.0)
	assert_float(PowderJarFx.flown(1.0, 0.3)).is_equal(1.0)
	var from := Vector2(10, -200)
	var to := Vector2(300, 100)
	assert_vector(PowderJarFx.path(from, to, 0.0, 170.0)).is_equal(from)
	assert_vector(PowderJarFx.path(from, to, 1.0, 170.0)).is_equal(to)
	assert_float(PowderJarFx.path(from, to, 0.5, 170.0).y).is_less(-200.0)


func test_only_the_jar_move_has_it_and_no_picture() -> void:
	var s := load("res://data/vfx/element/soda_powder.tres") as BossElementSet
	assert_array(s.jars.keys()).contains_exactly(["화약 항아리"])
	assert_object(s.jars["화약 항아리"]).is_same(load(DATA))
	assert_array(FxWarmup.collect([load(DATA)])["textures"]).is_empty()
	assert_array(FxWarmup.collect([load(DATA)])["flow"]).contains([PowderJarFx.JAR, BossHitFx.JET])


## 불은 주황과 노랑 (붉은색은 예고에만), 연기는 짙은 회색, 다음 예고가 설 때쯤엔 없다.
func test_colours_and_short_smoke() -> void:
	var d := load(DATA) as PowderJarData
	for c: Color in [d.palette.core, d.palette.body, d.palette.deep]:
		assert_float(c.h * 360.0).is_between(15.0, 60.0)
	for c: Color in [d.smoke_dark, d.smoke_light]:
		assert_float(c.s).is_less(0.15)
		assert_float(c.v).is_less(0.5)
	assert_float(d.life()).is_less_equal(1.2)
	assert_bool(d.hit.shade).is_false()
	assert_float(d.hit.crack).is_equal(0.0)  # 대마도 바닥 그을음 없음


## 불의 가장 긴 혀와 가장 먼 조각이 맞는 원 끝까지 (메인 12-25: 70%에서 끝나면 원 가장자리에서 그림 없이 맞는다), 멀리 넘지는 않는다.
func test_fire_and_shards_reach_the_edge() -> void:
	var d := load(DATA) as PowderJarData
	assert_float(d.shard_reach).is_between(0.9, 1.05)
	assert_float(d.fire_reach).is_between(1.0, 1.25)  # 그물 끝 — 뜯겨 보이는 끝은 이보다 안쪽
	assert_str(PowderJarFx.FIRE.code).contains("mix(0.55, reach, c0.g)")  # 아래 셈과 같은 식
	assert_str(PowderJarFx.FIRE.code).contains("1.0 - 0.3 * rear")
	assert_bool(d.hit.chips).is_true()  # 튀는 불씨 (0.55~1.05)
	var longest := 0.0
	for c: Color in PowderJarMesh.fire().surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
		longest = maxf(longest, lerpf(0.55, d.fire_reach, c.g))
	assert_float(longest).is_between(1.0, 1.25)


func test_mesh_is_one_pot_made_of_pieces() -> void:
	var m := PowderJarMesh.jar()
	assert_int(m.get_surface_count()).is_equal(1)
	var uv: PackedVector2Array = m.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	var pieces := {}
	for u in uv:
		if roundi(u.y) % 8 == PowderJarMesh.Kind.OUT:
			pieces[roundi(u.y) / 8] = true
	assert_int(pieces.size()).is_equal(PowderJarMesh.PARTS)
	assert_int((m.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3).is_less(2000)


func test_breaks_with_fire_or_as_a_dud() -> void:
	for lit: bool in [true, false]:
		var host: Node2D = auto_free(Node2D.new())
		add_child(host)
		var n := PowderJarFx.make(load(DATA))
		host.add_child(n)
		n.crack(Vector2(50, 60), 165.0, lit)
		assert_int(host.get_child_count()).is_equal(3 if lit else 1)
		assert_bool(n._cord.visible).is_false()
		n._process(0.5)
		assert_int(n.z_index).is_equal(0)  # 누운 조각은 몸 아래
		n._process(1.0)
		assert_bool(n.is_queued_for_deletion()).is_true()


## 입과 심지가 늘 보인다: 나는 동안 옹기 입이 보는 이 쪽(위)을 향한다.
func test_mouth_never_turns_away() -> void:
	for i in 21:
		assert_float((PowderJarFx.tumble(i / 20.0, 1.4) * Vector3(0, 0, 1)).dot(SteelTrapMesh.EYE)).is_greater(0.05)


func _thrower(host: Node2D) -> Enemy:
	var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
	e.data = load("res://data/enemies/tsushima_pirate_chief.tres") as EnemyData
	host.add_child(e)
	e.set_physics_process(false)
	for ph in e.data.phases:
		for p: EnemyAttackData in ph.patterns:
			if p and p.move_name == "화약 항아리":
				e.attack.data = p
	assert_str(e.attack.data.move_name).is_equal("화약 항아리")
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack.late_hold = 0.0
	e.attack._windup_total = 1.0
	e.attack._timer = 1.0
	e.attack.target_point = e.global_position + Vector2(0, 400)
	return e


func _host() -> Node2D:
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	return host


## 예고가 끝날 때까지 한 틀씩: 그려진 심지의 길이가 남은 때와 같다 (끌려 늘어나지 않는다), 끝에 과녁의 땅에 있다.
func test_drawn_fuse_is_the_time_left_and_lands_on_the_target() -> void:
	var e := _thrower(_host())
	var n := PowderJarFx.start(e)
	n.set_process(false)
	for i in 59:
		e.attack._timer -= 1.0 / 60.0
		n._process(1.0 / 60.0)
		var drawn := 0.0
		for k in range(1, n._rope.points.size()):
			drawn += n._rope.points[k].distance_to(n._rope.points[k - 1])
		var want := maxf(PowderJarFx.fuse_left(e.attack.strike_progress(), n.d.fuse), 3.0)
		assert_float(drawn).override_failure_message("%d칸: %.0f, 남은 때 %.0f" % [i, drawn, want]).is_less_equal(want + 0.5)
		if i > 10:
			assert_float(drawn).override_failure_message("%d칸: %.0f, 남은 때 %.0f" % [i, drawn, want]).is_greater(want * 0.8)
	assert_float(n._at.distance_to(e.attack.target_point)).is_less(n.d.px)


## 손을 떠난 뒤에는 대장이 밀려나도 길이 휘지 않는다.
func test_let_go_of_the_hand() -> void:
	var e := _thrower(_host())
	var n := PowderJarFx.start(e)
	n.set_process(false)
	e.attack._timer = 0.5
	n._process(1.0 / 60.0)
	var was := n._at
	e.global_position += Vector2(300, 0)
	n._process(1.0 / 60.0)
	assert_vector(n._at).is_equal_approx(was, Vector2(0.5, 0.5))


## 치는 순간 던진 항아리를 찾아 깬다 (메타로 이어짐), 두 번 깨지지 않는다. 깨지는 동안 새 항아리를 또 던질 수 있다.
func test_hit_finds_the_thrown_jar_once() -> void:
	var e := _thrower(_host())
	var n := PowderJarFx.start(e)
	assert_bool(PowderJarFx.hit(e, Vector2(300, 0), 165.0)).is_true()
	assert_bool(n.dud).is_false()
	assert_vector(n._fire.global_position).is_equal(Vector2(300, 0))
	assert_bool(is_instance_valid(n._smoke)).is_true()
	assert_bool(PowderJarFx.hit(e, Vector2(300, 0), 165.0)).is_false()
	var again := PowderJarFx.start(e)
	assert_bool(PowderJarFx.hit(e, Vector2(-300, 0), 165.0)).is_true()
	assert_vector(n._at).is_equal(Vector2(300, 0))
	assert_vector(again._at).is_equal(Vector2(-300, 0))


## 끊기거나 (휘청·새 예고) 대장이 사라지면 떨어져 불 없이 깨지고, 남는 것이 없다.
func test_cut_short_falls_without_fire() -> void:
	for how in 3:
		var host := _host()
		var e := _thrower(host)
		var n := PowderJarFx.start(e)
		n.set_process(false)
		e.attack._timer = 0.5
		n._process(1.0 / 60.0)
		match how:
			0: e.attack.cancel()
			1: e.attack.windup_serial += 1
			2: e.free()
		for i in 150:
			if not n.is_queued_for_deletion():
				n._process(1.0 / 60.0)
			if i == 40:
				assert_bool(n.dud).is_true()
				assert_float(n.broke).is_greater_equal(0.0)
		assert_object(n._fire).is_null()
		assert_bool(n.is_queued_for_deletion()).is_true()
		await get_tree().process_frame
		await get_tree().process_frame
		assert_int(host.get_children().filter(func(c: Node) -> bool: return c is PowderJarFx or c is MeshInstance2D).size()).is_equal(0)


## 시뮬(시계를 끼운 싸움)에는 그림을 안 만든다.
func test_none_in_simulation() -> void:
	var e := _thrower(_host())
	GameTime.clock = func() -> float: return 0.0
	var n := PowderJarFx.start(e)
	GameTime.clock = Callable()
	assert_object(n).is_null()
