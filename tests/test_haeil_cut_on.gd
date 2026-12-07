extends GdUnitTestSuite
## 순신 해일검기 연출 '다' 켬 (사용자 12-08 "추천대로"): 칼선·내딛어 베기·칼날 물결·칼빛 줄·가득 멈칫·끝 부서짐.
## 그림만 바뀌고 판정 px·피해는 그대로, 불러낸 순신(집 부르기)은 예전 물결 그대로.

const YI := preload("res://data/heroes/yi_sun_sin.tres")


func _haeil() -> HaeilSkill:
	return YI.kit.charge as HaeilSkill


func test_option_da_is_on_in_data() -> void:
	var s := _haeil()
	var c := s.cut
	assert_object(c).is_not_null()
	assert_object(s.body_motion).is_not_null()
	assert_bool(c.lunge).is_true()
	assert_float(c.slash_len_k).is_greater(0.0)
	assert_object(c.wave_art).is_not_null()
	assert_int(c.streaks).is_greater(0)
	assert_float(c.hold_time).is_greater(0.0)
	assert_object(c.break_vfx).is_not_null()
	assert_bool(c.full_only).is_true()  # 칼선·멈칫·부서짐은 가득만


func test_hit_box_px_unchanged() -> void:
	var s := _haeil()
	var c := s.cut
	var old := Vector2(s.wave_art_size.x * s.hit_body.size.x, s.wave_art_size.y * s.hit_body.size.y)
	var now := Vector2(c.art_size.x * c.hit_body.size.x, c.art_size.y * c.hit_body.size.y)
	assert_vector(now).is_equal_approx(old, Vector2(0.05, 0.05))
	# 판정 칸 가운데도 그대로 (세로 가운데 0.5 기준 위아래 같은 px)
	var old_c := (s.hit_body.position.y + s.hit_body.size.y * 0.5 - 0.5) * s.wave_art_size.y
	var now_c := (c.hit_body.position.y + c.hit_body.size.y * 0.5 - 0.5) * c.art_size.y
	assert_float(now_c).is_equal_approx(old_c, 0.05)
	# 그림 비율 = 텍스처 비율 (찌그러지지 않게)
	var r := float(c.wave_art.get_height()) / c.wave_art.get_width()
	assert_float(c.art_size.y / c.art_size.x).is_equal_approx(r, 0.001)


func test_configure_sets_projectile_art_only() -> void:
	var s := _haeil()
	var pr := Projectile.new()
	pr.damage = 33
	HaeilCut.configure(s.cut, pr, 1.0)
	assert_object(pr.art).is_same(s.cut.wave_art)
	assert_int(pr.blades).is_equal(s.cut.blades.y)
	assert_int(pr.ghosts).is_equal(s.cut.ghosts)
	assert_int(pr.damage).is_equal(33)
	pr.free()


func test_summoned_copy_keeps_old_wave() -> void:
	var d := HomeSummonData.get_default()
	for e: HomeSummonEntry in d.entries:
		if e.hero_id != &"yi_sun_sin":
			continue
		var c := e.final_def(_haeil())
		assert_object(c.get("cut")).is_null()
		assert_object(c.get("body_motion")).is_null()
		assert_object(_haeil().cut).is_not_null()  # 판 주인 것은 그대로
		return
	fail("집 부르기에 순신 칸이 없다")
