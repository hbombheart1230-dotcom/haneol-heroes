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


func test_mesh_is_one_pot_made_of_pieces() -> void:
	var m := PowderJarMesh.jar(true)
	assert_int(m.get_surface_count()).is_equal(1)
	var uv: PackedVector2Array = m.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	var pieces := {}
	for u in uv:
		if roundi(u.y) % 8 == PowderJarMesh.Kind.OUT:
			pieces[roundi(u.y) / 8] = true
	assert_int(pieces.size()).is_equal(PowderJarMesh.PARTS)
	assert_int((m.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3).is_less(2000)
	assert_object(PowderJarMesh.jar(false)).is_not_same(m)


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


## 치는 순간 던진 항아리를 찾아 깬다 (메타로 이어짐), 두 번 깨지지 않는다.
func test_hit_finds_the_thrown_jar_once() -> void:
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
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
	var n := PowderJarFx.start(e)
	assert_object(n).is_not_null()
	assert_bool(PowderJarFx.hit(e, Vector2(300, 0), 165.0)).is_true()
	assert_bool(n.dud).is_false()
	assert_bool(is_instance_valid(n._fire) and is_instance_valid(n._smoke)).is_true()
	assert_bool(PowderJarFx.hit(e, Vector2(300, 0), 165.0)).is_false()
