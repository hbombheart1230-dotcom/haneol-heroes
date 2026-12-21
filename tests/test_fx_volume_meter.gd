extends GdUnitTestSuite
## 효과 볼륨 재기 (tools/fx_volume): 같은 그림이면 0, 덮은 몫·진하기·묶음·먹/빛, 등급 규칙.


func _img(c: Color) -> Image:
	var i := Image.create(80, 80, false, Image.FORMAT_RGB8)
	i.fill(c)
	return i


func test_same_image_is_zero() -> void:
	var b := _img(Color(0.3, 0.5, 0.5))
	var r := FxVolumeMeter.measure(b, b)
	assert_float(r["area"]).is_equal(0.0)
	assert_int(r["parts"]).is_equal(0)


func test_quarter_dark_patch() -> void:
	var b := _img(Color(0.3, 0.5, 0.5))
	var a := b.duplicate() as Image
	a.fill_rect(Rect2i(0, 0, 40, 40), Color(0.05, 0.05, 0.1))
	var r := FxVolumeMeter.measure(a, b)
	assert_float(r["area"]).is_equal_approx(0.25, 0.01)
	assert_int(r["dark"]).is_greater(0)
	assert_int(r["light"]).is_equal(0)
	assert_int(r["parts"]).is_equal(1)


func test_two_patches_two_parts_and_summary() -> void:
	var b := _img(Color(0.3, 0.5, 0.5))
	var a := b.duplicate() as Image
	a.fill_rect(Rect2i(0, 0, 16, 16), Color(1, 1, 1))
	a.fill_rect(Rect2i(48, 48, 16, 16), Color(1, 1, 1))
	var m := FxVolumeMeter.new()
	m.add(a, b)
	m.add(b, b)
	var s := m.summary()
	assert_int(s["parts"]).is_equal(2)
	assert_float(s["light"]).is_equal(1.0)
	assert_float(s["vis"]).is_equal_approx(m.dt, 0.0001)
	assert_float(s["volume"]).is_greater(0.0)
	assert_float(s["hold"]).is_equal_approx(m.dt, 0.0001)


func test_grade_rule() -> void:
	var d := EnemyData.new()
	d.is_boss = true
	assert_int(FxVolumeTable.tier_for(d, 0)).is_equal(3)
	assert_int(FxVolumeTable.tier_for(d, 1)).is_equal(4)
	assert_int(FxVolumeTable.tier_for(d, 2)).is_equal(4)
	var el := EnemyData.new()
	el.is_elite = true
	assert_int(FxVolumeTable.tier_for(el, 0)).is_equal(1)
	assert_int(FxVolumeTable.tier_for(el, 2)).is_equal(2)


func test_percent_against_table() -> void:
	var t := FxVolumeTable.new()
	t.volume = PackedFloat32Array([0, 0, 0, 0.2, 0])
	t.peak = PackedFloat32Array([0, 0, 0, 0.4, 0])
	var p := t.percent({"peak": 0.2, "mean": 0.1, "vis": 1.0, "hold": 0.5, "inten": 0.3, "volume": 0.1}, 3)
	assert_float(p["volume"]).is_equal_approx(50.0, 0.01)
	assert_float(p["peak"]).is_equal_approx(50.0, 0.01)


func test_whole_screen_tint_is_not_fx() -> void:
	var base := Image.create(64, 64, false, Image.FORMAT_RGB8)
	base.fill(Color(0.5, 0.5, 0.5))
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	img.fill(Color(0.3, 0.3, 0.3))  # 화면 전체가 어두워짐: 효과 아님
	assert_float(FxVolumeMeter.measure(img, base)["area"]).is_equal(0.0)
