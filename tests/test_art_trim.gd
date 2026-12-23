extends GdUnitTestSuite
## 지금 그림 손질 (12-23, ArtTrim): 갈다합 도끼 — 판정 밖 옅게, 같은 그림 한 장, 영웅 뒤, 남는 뭉치 없음. 판정·시간은 그대로.


func _fx() -> EnemyFxSet:
	return load("res://data/vfx/enemy/galdahap_fx.tres") as EnemyFxSet


func _move(kind: EnemyAttackData.Kind, name: String, r: float = 220.0) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = kind
	d.move_name = name
	d.radius = r
	d.angle_degrees = 110.0
	return d


func test_only_the_axe_swing_is_trimmed() -> void:
	var t := ArtTrim.trims(_fx(), _move(EnemyAttackData.Kind.CONE, "도끼 휘두르기"))
	assert_object(t).is_not_null()
	assert_float(t.outside).is_equal_approx(0.35, 0.001)
	assert_object(ArtTrim.trims(_fx(), _move(EnemyAttackData.Kind.SLAM, "도끼 내려찍기"))).is_null()
	assert_object(ArtTrim.trims(load("res://data/vfx/enemy/tsushima_fx.tres") as EnemyFxSet, _move(EnemyAttackData.Kind.CONE, "도끼 휘두르기"))).is_null()


func test_area_is_the_hit_area() -> void:
	var a := ArtTrim.area(_move(EnemyAttackData.Kind.CONE, "x"), Vector2(10, 20), Vector2(99, 99), Vector2.DOWN)
	assert_vector(a["at"]).is_equal(Vector2(10, 20))
	assert_float(a["r"]).is_equal(220.0)
	assert_float(rad_to_deg(a["half"])).is_equal_approx(55.0, 0.01)
	assert_vector(ArtTrim.area(_move(EnemyAttackData.Kind.SLAM, "x"), Vector2.ZERO, Vector2(99, 99), Vector2.DOWN)["at"]).is_equal(Vector2(99, 99))
	assert_float(ArtTrim.area(_move(EnemyAttackData.Kind.PULL, "x"), Vector2.ZERO, Vector2.ZERO, Vector2.DOWN)["r"]).is_equal(0.0)


## 감싼 동안만 제 층에 그리고, 끝나면 늘 쓰던 층으로. 다른 적의 그림 재질은 건드리지 않는다.
func test_draws_on_its_own_layer_only_while_wrapped() -> void:
	var was := Feedback.instance
	var fb := auto_free(Feedback.new()) as Feedback
	fb.fx = auto_free(FxLayer.new())
	add_child(fb.fx)
	add_child(fb)
	var atk := EnemyAttack.new(_move(EnemyAttackData.Kind.CONE, "도끼 휘두르기"))
	atk.aim_dir = Vector2.RIGHT
	var seen: Array = []
	var base := VfxDecals.new(fb.feel)
	for i in 3:
		ArtTrim.wrap(_fx(), atk.data, Vector2(5, 6), atk, func() -> void: seen.append(ArtTrim.layer_or(base)))
	assert_bool(ArtTrim.on()).is_false()
	assert_object(ArtTrim.layer_or(base)).is_same(base)
	assert_object(seen[0]).is_not_same(base)
	assert_object(seen[0]).is_not_same(seen[1])  # 번갈아
	assert_object(seen[0]).is_same(seen[2])
	var mats := ArtTrim.materials(seen[0])
	assert_int(mats.size()).is_greater(2)
	for m in mats:
		assert_that(m.get_shader_parameter("area")).is_equal(Vector4(5, 6, 220, deg_to_rad(55.0)))
	for m in ArtTrim.materials(base):
		assert_that(m.get_shader_parameter("area_on")).is_null()
	assert_int((seen[0] as VfxDecals).z_index).is_equal(fb.feel.skill_art_z)
	base.free()
	Feedback.instance = was


func test_one_picture_no_lump_behind_the_hero() -> void:
	var s := _fx().element
	assert_int(s.cone_art.piece_count).is_equal(0)
	assert_int(s.cone_art.stack.layers.size()).is_equal(0)
	assert_bool(s.cone.under_bodies).is_true()
	for n in s.cone.dust_by_tier:
		assert_int(n).is_equal(0)  # 눈 덩이가 영웅 위(z 5)에 떴다
	assert_bool(s.mark_cone).is_false()
	assert_bool(s.late_moves.has("도끼 휘두르기")).is_false()
	assert_bool(s.late_moves.has("도끼 내려찍기")).is_true()
