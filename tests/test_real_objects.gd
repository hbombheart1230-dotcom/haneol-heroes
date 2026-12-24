extends GdUnitTestSuite
## 싸움에 나오는 물건이 전장과 같은 세상에 있어 보이게 (12-24): 전장 물들임 값 (StageLook.object_light·object_shade),
## 밧줄 띠 (RopeStrand: 그림자 띠·빛 쪽 뒤집힘이 한 묶음 = 그리기 한 번), 발밑 그림자 (PropShadow.blot).

const LOOKS := "res://data/stages/looks/"


func after_test() -> void:
	StageLook.now = null


func test_every_stage_look_has_object_tint() -> void:
	var n := 0
	for f in DirAccess.get_files_at(LOOKS):
		if not f.ends_with(".tres"):
			continue
		var l := load(LOOKS + f) as StageLook
		if l == null:  # 같은 폴더의 다른 자료 (얼음 바닥)
			continue
		n += 1
		assert_bool(l.object_light.is_equal_approx(Color.WHITE)).override_failure_message("%s: 빛 색이 비었다" % f).is_false()
		assert_float(l.object_light.get_luminance()).override_failure_message("%s: 빛 색이 너무 어둡다" % f).is_greater(0.6)
		assert_float(l.object_shade.get_luminance()).override_failure_message("%s: 그늘 색이 밝다" % f).is_less(0.2)
	assert_int(n).is_greater_equal(30)


func test_tint_falls_back_without_a_look() -> void:
	StageLook.now = null
	assert_bool(StageLook.light_now().is_equal_approx(Color.WHITE)).is_true()
	assert_bool(StageLook.shade_now().is_equal_approx(StageLook.SHADE)).is_true()
	var l := load(LOOKS + "manchuria_395.tres") as StageLook
	StageLook.now = l
	assert_bool(StageLook.light_now().is_equal_approx(l.object_light)).is_true()
	assert_bool(StageLook.shade_now().is_equal_approx(l.object_shade)).is_true()


func test_floor_grade_sets_the_look_in_use() -> void:
	var map := auto_free(Arena.MapLayer.new()) as Arena.MapLayer
	var l := load(LOOKS + "noryang_night.tres") as StageLook
	map.grade(1.0, 1.0, l)
	assert_object(StageLook.now).is_same(l)


## 줄 + 그림자 + 자국 + 먼지가 모두 한 삼각형 묶음에 쌓인다 (flush 한 번 = 그리기 한 번).
func test_rope_shadow_and_body_share_one_batch() -> void:
	var s := RopeStrand.new()
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(40, 0), Vector2(80, 0), Vector2(120, 0)])
	s.cast(pts, PackedFloat32Array([30, 30, 30, 30]), 20.0, 0.5)
	assert_int(s._pts.size()).is_equal(8)
	s.line(pts, 20.0, Color.WHITE)
	assert_int(s._pts.size()).is_equal(16)  # 곧은 줄: 뒤집힘 없음
	assert_int(s._idx.size()).is_equal(36)  # 띠 둘 × 도막 셋 × 삼각형 둘
	s.clear()
	assert_int(s._pts.size()).is_equal(0)


## 그림자는 뜬 만큼 아래로 떨어지고 옅어진다. 닿은 곳이 가장 진하다.
func test_shadow_drops_and_fades_with_height() -> void:
	var s := RopeStrand.new()
	s.cast(PackedVector2Array([Vector2(0, 0), Vector2(100, 0)]), PackedFloat32Array([0, 200]), 20.0, 0.6)
	assert_float(s._cols[0].a).is_equal_approx(0.6, 0.001)
	assert_float(s._cols[2].a).is_less(0.3)
	assert_float((s._pts[2].y + s._pts[3].y) * 0.5).is_greater(150.0)
	assert_float(s._uvs[0].y).is_between(2.0, 3.0)  # 번지는 띠 표시


## 줄이 돌아 빛 쪽이 바뀌면 띠를 끊어 잇는다 (꼬임 방향은 그대로, 점 둘이 더 든다).
func test_rope_splits_where_the_lit_side_flips() -> void:
	var s := RopeStrand.new()
	s.line(PackedVector2Array([Vector2(0, 0), Vector2(50, 0), Vector2(50, 50), Vector2(0, 50), Vector2(-40, 50)]), 10.0, Color.WHITE)
	assert_int(s._pts.size()).is_greater(10)
	var flipped := 0
	for uv in s._uvs:
		if uv.y > 3.5:
			flipped += 1
	assert_int(flipped).is_greater(0)
	assert_int(flipped).is_less(s._uvs.size())


## 꼬임을 끝에 붙이면 줄 길이가 바뀌어도 끝 점의 UV가 같다.
func test_twist_sticks_to_the_tail() -> void:
	var a := RopeStrand.new()
	a.line(PackedVector2Array([Vector2(0, 0), Vector2(100, 0)]), 10.0, Color.WHITE, 0.0, Vector2.ZERO, true)
	var b := RopeStrand.new()
	b.line(PackedVector2Array([Vector2(0, 0), Vector2(60, 0), Vector2(260, 0)]), 10.0, Color.WHITE, 0.0, Vector2.ZERO, true)
	assert_float(a._uvs[a._uvs.size() - 1].x).is_equal_approx(b._uvs[b._uvs.size() - 1].x, 0.01)
	assert_float(a._uvs[0].x).is_greater(0.0)  # 음수 UV는 흙먼지 표시라 쓰지 않는다


func test_blot_draws_once_in_the_stage_shade() -> void:
	var c := auto_free(Node2D.new()) as Node2D
	add_child(c)
	var ran := [false]
	c.draw.connect(func() -> void:
		PropShadow.blot(c, Vector2(10, 10), 40.0)
		ran[0] = true)
	c.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(ran[0]).is_true()
	assert_float(PropShadow.BLOT_ALPHA).is_between(0.3, 0.8)
