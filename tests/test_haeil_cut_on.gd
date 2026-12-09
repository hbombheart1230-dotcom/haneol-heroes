extends GdUnitTestSuite
## 순신 해일검기 연출 '다' 켬 (사용자 12-08 "추천대로"): 칼선·내딛어 베기·칼날 물결·칼빛 줄·가득 멈칫·끝 부서짐.
## 그림만 바뀌고 판정 px·피해는 그대로, 불러낸 순신(집 부르기)은 예전 물결 그대로.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
## 예전 해일 물결 (12-08 칼바람 뒤로는 원정 도움 순신만 씀). 물결·조준 길 규칙은 이것으로 잰다.
const WAVE := preload("res://data/heroes/yi_sun_sin_haeil_wave.tres")


func _haeil() -> HaeilSkill:
	return WAVE as HaeilSkill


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


## 사용자 12-08 S20 "칼에서 나가는 것처럼 해 준다며": 물결이 칼선에서 태어나고(뒤는 안 그림), 칼선 뒤에 나온다, 칼선은 물결 위에.
func test_full_wave_emerges_from_blade_line() -> void:
	var s := _haeil()
	var c := s.cut
	assert_bool(c.emerge).is_true()
	assert_bool(c.slash_over).is_true()
	assert_float(c.emerge_delay).is_between(0.05, 0.08)
	var pr := Projectile.new()
	HaeilCut.configure(c, pr, 1.0, true)
	assert_float(pr.emerge_px).is_equal(c.slash_ahead_px)
	assert_float(pr.emerge_delay).is_equal(c.emerge_delay)
	assert_bool(pr.art_below_strips).is_true()
	assert_object(pr.hit_body).is_equal(c.hit_body)  # 판정 그대로
	pr.free()
	var part := Projectile.new()  # 1~3칸도 칼에서 (사용자 12-08 '전이랑 같이 통짜로 나가')
	HaeilCut.configure(c, part, 0.5, false)
	assert_float(part.emerge_px).is_equal(c.slash_ahead_px)
	assert_bool(part.art_below_strips).is_true()
	part.free()


func test_art_emerge_clips_behind_line() -> void:
	var rect := Rect2(-60, -20, 100, 40)  # 그림 x -60~40
	assert_float(ArtEmerge.line_x(0.0, 10.0, 2.0)).is_equal(-INF)
	assert_float(ArtEmerge.hidden(rect, 0.0, 1.0, -INF)).is_less_equal(0.0)  # 칼선 없음 = 다 그림
	# 칼선 앞 70px, 크기 2배, 아직 안 나아감 → 탄 좌표 35: 그림 -60~35는 안 그림 (95%)
	var line := ArtEmerge.line_x(70.0, 0.0, 2.0)
	assert_float(line).is_equal_approx(35.0, 0.001)
	assert_float(ArtEmerge.hidden(rect, 0.0, 1.0, line)).is_equal_approx(0.95, 0.001)
	# 늘어남 x 0.5배면 그려지는 x는 -30~20 → 다 칼선 뒤
	assert_float(ArtEmerge.hidden(rect, 0.0, 0.5, line)).is_equal(1.0)
	# 200px 나아가면 칼선이 탄 뒤로 (-65) → 다 그림
	assert_float(ArtEmerge.hidden(rect, 0.0, 1.0, ArtEmerge.line_x(70.0, 200.0, 2.0))).is_less_equal(0.0)
	# 뒤로 30 옮긴 잔상은 같은 칼선에서 더 많이 가려진다
	var near := ArtEmerge.line_x(70.0, 100.0, 2.0)  # -15
	assert_float(ArtEmerge.hidden(rect, -30.0, 1.0, near)).is_greater(ArtEmerge.hidden(rect, 0.0, 1.0, near))
