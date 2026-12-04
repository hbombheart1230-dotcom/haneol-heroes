extends GdUnitTestSuite
## 영웅 색 띠 (VfxRamp): 정점 색 싣기·풀기 (셰이더 ink_decal과 같은 식), 띠 한 장, 띠 없는 그림은 예전 값 그대로.


## shaders/ink_decal.gdshader의 풀기와 같은 식.
func _unpack(c: Color) -> Dictionary:
	var ramped := c.g >= 0.5
	return {"ramped": ramped, "row": floori(c.b * 4.0 + 0.001), "twist": fposmod(c.b * 4.0 + 0.001, 1.0) * 4.0,
		"flick": (c.g - 0.5 if ramped else c.g) * 2.0}


func test_pack_round_trips_flicker_twist_row_and_flag() -> void:
	var r := VfxRamp.new()
	for row in 4:
		r.row = row
		for fl in [0.0, 0.3, 1.0]:
			for tw in [0.0, 1.2, 3.9]:
				var u := _unpack(VfxRamp.pack(1.2, fl, tw, 0.7, r))
				assert_bool(u["ramped"]).is_true()
				assert_int(u["row"]).is_equal(row)
				assert_float(u["flick"]).is_equal_approx(fl, 0.003)
				assert_float(u["twist"]).is_equal_approx(tw * 0.99, 0.01)


func test_no_ramp_keeps_old_meaning() -> void:
	for fl in [0.0, 0.5, 1.0]:
		var c := VfxRamp.pack(1.0, fl, 2.0, 0.4)
		var u := _unpack(c)
		assert_bool(u["ramped"]).is_false()
		assert_int(u["row"]).is_equal(0)
		assert_float(u["flick"]).is_equal_approx(fl, 0.003)
		assert_float(c.r).is_equal(1.0)
		assert_float(c.a).is_equal_approx(0.4, 0.0001)


func test_flicker_one_without_ramp_is_not_read_as_ramped() -> void:
	assert_float(VfxRamp.pack(1.0, 1.0, 0.0, 1.0).g).is_less(0.5)
	assert_bool(_unpack(VfxRamp.pack(1.0, 1.0, 0.0, 1.0))["ramped"]).is_false()


func test_atlas_holds_each_hero_row() -> void:
	var tex := VfxRamp.atlas()
	assert_int(tex.get_width()).is_equal(VfxRamp.ATLAS_W)
	assert_int(tex.get_height()).is_equal(VfxRamp.ROWS)
	var rows := {}
	for p in VfxRamp.ALL:
		var r := load(p) as VfxRamp
		assert_object(r).is_not_null()
		assert_bool(rows.has(r.row)).override_failure_message("row %d twice" % r.row).is_false()
		rows[r.row] = true
		var img := tex.get_image()
		var dark := img.get_pixel(0, r.row)
		var light := img.get_pixel(VfxRamp.ATLAS_W - 1, r.row)
		assert_float(light.get_luminance()).is_greater(dark.get_luminance())


func test_yi_ramp_has_no_red() -> void:
	var r := load("res://data/vfx/ramp/yi_sun_sin.tres") as VfxRamp
	for c in r.gradient.colors:
		assert_bool(c.r > c.b + 0.05 and c.r > c.g).override_failure_message(str(c)).is_false()


const YI_ART := ["res://data/vfx/skill/yi_sun_sin_haeryong.tres", "res://data/vfx/skill/yi_sun_sin_counter.tres",
	"res://data/vfx/skill/yi_sun_sin_pado.tres", "res://data/vfx/skill/yi_sun_sin_pado_burst.tres",
	"res://data/vfx/stage_look/yi_water_pillar.tres", "res://data/vfx/stage_look/yi_sea_dragon.tres",
	"res://data/vfx/stage_look/yi_ring_reverse.tres", "res://data/vfx/stage_look/yi_tidal_crest.tres"]


func test_yi_skill_art_uses_the_yi_ramp_with_option_c() -> void:  # 사용자 결정 2026-12-02: 안 다
	var yi := load("res://data/vfx/ramp/yi_sun_sin.tres") as VfxRamp
	assert_float(yi.shape_glow).is_greater(0.0)
	assert_float(yi.flash).is_greater(0.0)
	assert_float(VfxRamp.flash_strength()).is_greater_equal(yi.flash)
	for p in YI_ART:
		assert_object((load(p) as SkillVfxData).ramp).override_failure_message(p).is_same(yi)


func test_enemy_and_stage_art_have_no_ramp() -> void:
	for p in ["res://data/vfx/enemy_muzzle.tres",
			"res://data/vfx/stage/cannon_muzzle.tres", "res://data/vfx/stage/fire_burst.tres"]:
		assert_bool(ResourceLoader.exists(p)).override_failure_message(p).is_true()
		assert_object((load(p) as SkillVfxData).ramp).override_failure_message(p).is_null()


func test_no_twist_packs_to_zero_twist_after_shader_bias() -> void:  # 셰이더: max(fract(b×4+0.001)×4 − 0.004, 0)
	var c := VfxRamp.pack(1.0, 0.5, 0.0, 1.0)
	assert_float(maxf(fposmod(c.b * 4.0 + 0.001, 1.0) * 4.0 - 0.004, 0.0)).is_equal(0.0)


func test_ramped_art_packs_ramp_flag() -> void:
	var d := load(YI_ART[0]) as SkillVfxData
	assert_float(d.ink_color(1.0, 1.0).g).is_greater_equal(0.5)


func test_each_hero_art_uses_its_own_ramp() -> void:  # 사용자 결정 2026-12-02: 광개토·세종 띠 켬 (안 다)
	for pair in [["gwanggaeto", "gw"], ["sejong", "sj"], ["shin_saimdang", "sa"]]:  # 사임당 띠 켬 2026-12-02
		var r := load("res://data/vfx/ramp/%s.tres" % pair[0]) as VfxRamp
		assert_float(r.shape_glow).is_greater(0.0)
		var n := 0
		for dir_prefix in [["res://data/vfx/skill/", pair[0] + "_"], ["res://data/vfx/stage_look/", pair[1] + "_"]]:
			for f in DirAccess.get_files_at(dir_prefix[0]):
				var fname := f.trim_suffix(".remap")
				if fname.begins_with(dir_prefix[1]) and fname.ends_with(".tres"):
					var art := load(dir_prefix[0] + fname) as SkillVfxData
					if art.piece_mode == SkillVfxData.PieceMode.SCROLL:  # 두루마리는 그려진 색 그대로 (띠를 입히면 한지가 흰 네모로)
						assert_object(art.ramp).override_failure_message(fname).is_null()
						continue
					assert_object(art.ramp).override_failure_message(fname).is_same(r)
					n += 1
		assert_int(n).is_greater(3)


func test_ramp_rows_in_range_and_no_red_hue_in_any_ramp() -> void:
	for p in VfxRamp.ALL:
		var r := load(p) as VfxRamp
		assert_int(r.row).override_failure_message(p).is_between(0, VfxRamp.ROWS - 1)
		for c in r.gradient.colors:  # 빨강·주황(색상 0~25°·335°~, 채도 있음)만 막음 — 금·청동(40° 안팎)은 괜찮다
			var red := c.s > 0.35 and c.v > 0.25 and (c.h < 25.0 / 360.0 or c.h > 335.0 / 360.0)
			assert_bool(red).override_failure_message("%s %s h=%.0f" % [p, c, c.h * 360.0]).is_false()


func test_every_hero_ramp_has_dark_rim_under_shape_glow() -> void:  # 밝은 바닥에서도 모양 빛이 읽히게 (2026-12-02)
	for p in VfxRamp.ALL:
		var r := load(p) as VfxRamp
		assert_float(r.shape_rim).override_failure_message(p).is_greater(0.0)
		assert_float(r.shape_rim_scale).override_failure_message(p).is_greater(1.08)  # 빛(1.08)보다 커야 빛 둘레가 먹 위
		assert_float(r.shape_rim_color.v).override_failure_message(p).is_less(0.15)  # 먹 (빨강 아님)


func test_rim_layers_sit_under_glow_and_art() -> void:
	var dec := VfxDecals.new()
	assert_bool(dec._rim.show_behind_parent).is_true()
	assert_bool(dec._rim.get_index() < dec._glow.get_index()).is_true()  # 먹 → 빛 → 그림 순
	assert_object(dec._rim.material).is_null()  # 보통 섞기 (더하기 아님)
	assert_bool(dec._rim.get_index() < dec.pieces.get_index()).is_true()  # 조각 묶음 먹도 이 층 → 조각·자국 그림을 덮지 않음
	assert_bool(dec.pieces.has_method("draw_rim")).is_true()
	dec.free()
