extends GdUnitTestSuite
## 전장 흠 둘째 묶음 (37): 테 없는 번짐, 해시계 귀퉁이 먹, 흩어진 소다 불, 지도 밖을 비춰 잇기.


func test_soft_blot_has_no_rim() -> void:
	var img := InkSoftBlot.tex().get_image()
	var n := img.get_width()
	for i in n:
		for at: Vector2i in [Vector2i(i, 0), Vector2i(i, n - 1), Vector2i(0, i), Vector2i(n - 1, i)]:
			assert_float(img.get_pixelv(at).a).is_equal_approx(0.0, 0.01)
	var step := 0.0
	for y in n:
		for x in n - 1:
			step = maxf(step, absf(img.get_pixel(x + 1, y).a - img.get_pixel(x, y).a))
	assert_float(step).is_less(0.12)  # 곧장 끊기는 테가 없다
	assert_float(img.get_pixel(n / 2, n / 2).a).is_greater(0.5)


func test_sundial_ink_stays_in_the_corners() -> void:
	var vp := Vector2(720, 1280)
	for thick: float in [44.0, 110.0]:
		var blots := SundialFx.corner_blots(vp, thick, 1.0)
		assert_int(blots.size()).is_equal(12)
		for b in blots:
			var at: Vector2 = b[0]
			var reach := maxf(b[1].x, b[1].y)
			for mid: Vector2 in [vp * 0.5, Vector2(vp.x * 0.5, 0.0), Vector2(vp.x * 0.5, vp.y), Vector2(0.0, vp.y * 0.5), Vector2(vp.x, vp.y * 0.5)]:
				assert_float(at.distance_to(mid)).is_greater(reach * 0.8)  # 가운데와 네 변 가운데는 비어 있다 (번짐 끝 두 푼은 늘 옅다)


func test_soda_fire_is_scattered_inside_the_circle() -> void:
	var d := load("res://data/vfx/flow/soda_floor.tres") as FlowFlamesData
	assert_int(d.spots).is_greater(6)
	for turn: float in [-8.0, 0.0, 8.0]:
		var all := FlowFlames.scatter(100.0, d.spots, turn)
		assert_int(all.size()).is_equal(d.spots)
		var far := 0.0
		for e in all:
			var a: Vector2 = e[0]
			var b: Vector2 = e[1]
			assert_float(maxf(a.length(), b.length())).is_less_equal(100.01)
			assert_float(a.distance_to(b)).is_between(10.0, 80.0)  # 원을 가로지르는 긴 줄이 없다
			far = maxf(far, maxf(a.length(), b.length()))
		assert_float(far).is_greater(92.0)


## 예전처럼 긴 줄로도 쓸 수 있다 (spots 0).
func test_rows_still_draw() -> void:
	var d := (load("res://data/vfx/flow/soda_floor.tres") as FlowFlamesData).duplicate() as FlowFlamesData
	d.spots = 0
	var fx := FlowFlames.light(self, d, 100.0, 1.0)
	auto_free(fx)
	await await_idle_frame()
	await await_idle_frame()
	assert_object(fx).is_not_null()
	assert_float(FlowFlames.ends(100.0, d.rows[0])[0].length()).is_equal_approx(100.0, 0.1)


func test_map_is_mirrored_past_its_edge_without_paper_band() -> void:
	var arena: Arena = auto_free(Arena.new())
	add_child(arena)
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	for id in ["yodong_402", "manchuria_395", "silla_relief_400", "chochungdo", "chochungdo2_garden", "myeongnyang_1597", "tsushima_1419"]:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		arena.apply_theme(st)
		arena.clamp_camera(cam)
		assert_bool(arena.fringe.visible).override_failure_message(id).is_false()
		assert_that(arena.map.rect).is_equal(st.background_rect)  # 지도 자리는 그대로
		assert_bool(arena.map.spill == Vector2.ZERO).override_failure_message(id).is_false()
	arena.apply_theme(load("res://data/stages/hansan_1592.tres") as StageTheme)
	arena.clamp_camera(cam)
	assert_that(arena.map.spill).is_equal(Vector2.ZERO)


## 그림 지도가 있는 전장은 모두: 카메라가 끝에 붙은 채 큰 타로 흔들려도 그림 밖(한지색 줄)이 안 보인다. 한지 띠가 남은 전장도 없다.
func test_shake_at_the_edge_never_shows_bare_paper() -> void:
	var arena: Arena = auto_free(Arena.new())
	add_child(arena)
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	var far: float = 18.0 + maxf(Feedback.feel_data().finisher_kick_px, HeroKnockData.get_default().edge_kick_px)  # 흔들림 끝 + 가장 센 밀림
	var seen := 0
	for f in DirAccess.get_files_at("res://data/stages"):
		var st := load("res://data/stages/" + f.trim_suffix(".remap")) as StageTheme
		if st == null or st.background_path == "" or not st.background_rect.has_area():
			continue
		seen += 1
		arena.apply_theme(st)
		arena.clamp_camera(cam)
		var view := Rect2(cam.limit_left, cam.limit_top, cam.limit_right - cam.limit_left, cam.limit_bottom - cam.limit_top).grow(far)
		assert_bool(arena.map.drawn_rect().encloses(view)).override_failure_message(f).is_true()
		assert_bool(arena.fringe.visible).override_failure_message(f).is_false()
		assert_int(arena.map.texture_repeat).is_equal(CanvasItem.TEXTURE_REPEAT_MIRROR)
	assert_int(seen).is_equal(12)
