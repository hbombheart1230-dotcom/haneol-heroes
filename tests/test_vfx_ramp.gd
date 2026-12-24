extends GdUnitTestSuite
## 영웅 색 띠 (VfxRamp): 정점 색 싣기·풀기 (셰이더 ink_decal과 같은 식), 띠 한 장, 띠 없는 그림은 예전 값 그대로.


## shaders/ink_decal.gdshader의 풀기와 같은 식.
func _unpack(c: Color) -> Dictionary:
	var ramped := c.g >= 0.5
	return {"ramped": ramped, "row": floori(c.b * VfxRamp.ROWS + 0.001), "twist": fposmod(c.b * VfxRamp.ROWS + 0.001, 1.0) * 4.0,
		"flick": (c.g - 0.5 if ramped else c.g) * 2.0}


func test_pack_round_trips_flicker_twist_row_and_flag() -> void:
	var r := VfxRamp.new()
	for deep in [0, 1]:  # 기술 모습 성장 물듦(LookTier): 영웅 줄 ×2 + 짙은 띠
		for row in 4:
			r.row = row
			VfxRamp.deep_rows[row] = deep
			for fl in [0.0, 0.3, 1.0]:
				for tw in [0.0, 1.2, 3.9]:
					var u := _unpack(VfxRamp.pack(1.2, fl, tw, 0.7, r))
					assert_bool(u["ramped"]).is_true()
					assert_int(u["row"]).is_equal(row * 2 + deep)
					assert_float(u["flick"]).is_equal_approx(fl, 0.003)
					assert_float(u["twist"]).is_equal_approx(tw * 0.99, 0.01)
	VfxRamp.deep_rows = PackedInt32Array([0, 0, 0, 0])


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
		var at := VfxRamp.atlas_row(r) - (VfxRamp.atlas_row(r) % 2)  # 칸 첫 줄 (덧띠 slot이면 영웅 줄 뒤 칸)
		assert_bool(rows.has(at)).override_failure_message("atlas row %d twice" % at).is_false()
		rows[at] = true
		var img := tex.get_image()
		for y in [at, at + 1]:  # 기본 띠·물듦 짙은 띠
			var dark := img.get_pixel(0, y)
			var light := img.get_pixel(VfxRamp.ATLAS_W - 1, y)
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


## 띠 없이 그려진 색 그대로 쓰는 그림: 광개토 3번 갈라짐·도장은 금·먹색만 (12-09 사용자 승인 "2·3번 보라·금 둥근 원" →
## 2번 보랏빛 줄과 색으로도 갈리게). 기술 모습 성장 꾸밈(물듦·먹 꼬리·4단계 표지)도 이 둘에는 안 붙는다.
const OWN_COLOUR := ["gwanggaeto_conqueror_stamp.tres", "sj_glyph_spark.tres"]  # 3번 왕관 고리는 12-14 쪽빛 띠 (gwanggaeto_crown, 금 없이); 세종 정음진 글자 조각 (12-15 모양, 색은 12-16 사용자 예외로 금빛)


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
					if art.piece_mode == SkillVfxData.PieceMode.SCROLL or OWN_COLOUR.has(fname):  # 두루마리는 그려진 색 그대로 (띠를 입히면 한지가 흰 네모로)
						assert_object(art.ramp).override_failure_message(fname).is_null()
						continue
					assert_object(art.ramp).override_failure_message(fname).is_not_null()
					assert_int(art.ramp.row).override_failure_message(fname).is_equal(r.row)  # 제 띠 또는 같은 영웅 덧띠 (광개토 금빛 12-09)
					n += 1
		assert_int(n).is_greater(3)


func test_ramp_rows_in_range_and_no_red_hue_in_any_ramp() -> void:
	for p in VfxRamp.ALL:
		var r := load(p) as VfxRamp
		assert_int(r.row).override_failure_message(p).is_between(0, VfxRamp.HEROES - 1)
		for c in r.gradient.colors + (r.deep.colors if r.deep else PackedColorArray()) + (r.deep_lit.colors if r.deep_lit else PackedColorArray()):  # 빨강·주황(색상 0~25°·335°~, 채도 있음)만 막음 — 금·청동(40° 안팎)은 괜찮다
			var red := c.s > 0.35 and c.v > 0.25 and (c.h < 25.0 / 360.0 or c.h > 335.0 / 360.0)
			assert_bool(red).override_failure_message("%s %s h=%.0f" % [p, c, c.h * 360.0]).is_false()


## 광개토 금빛 덧띠 (12-09): 제 칸(4)에 담기고, 성장 단계는 광개토 줄(row 1)을 따른다. 4번 낙뢰만 푸른 기본 띠.
func test_gold_slot_follows_gwanggaeto_tier() -> void:
	var gold := load("res://data/vfx/ramp/gwanggaeto_gold.tres") as VfxRamp
	var base := load("res://data/vfx/ramp/gwanggaeto.tres") as VfxRamp
	VfxRamp.deep_rows = PackedInt32Array([0, 0, 0, 0])
	assert_int(VfxRamp.atlas_row(gold)).is_equal(8)
	VfxRamp.deep_rows[base.row] = 1
	assert_int(VfxRamp.atlas_row(gold)).is_equal(9)
	VfxRamp.deep_rows = PackedInt32Array([0, 0, 0, 0])
	var bolt := load("res://data/vfx/skill/gwanggaeto_lightning.tres") as SkillVfxData
	var trail := load("res://data/vfx/skill/gw_new/thunder_trail_new.tres") as SkillVfxData
	assert_object(bolt.ramp).is_same(base)
	assert_object(trail.ramp).is_same(gold)
	assert_int(trail.accent_every).is_greater(0)


## 빛 테 먹 (12-16 대장 효과 대비 안 A): 군대 짙은 줄은 밝은 끝(빛 테).
func test_army_deep_row_uses_light_edge() -> void:
	var row := VfxRamp.ARMY_SLOT * 2 + 1  # 왜군 칸 짙은 줄
	for p in ["res://data/vfx/ramp/army_waegun.tres", "res://data/vfx/ramp/army_north.tres"]:  # 초충도(밝은 종이 바닥)는 먹 그대로가 더 잘 보여 빼둠
		var r := load(p) as VfxRamp
		assert_object(r.deep_lit).override_failure_message(p).is_not_null()
		assert_float(r.deep_lit.sample(1.0).v).override_failure_message(p).is_greater(0.85)  # 밝은 끝
		assert_float(r.deep_lit.sample(0.0).v).override_failure_message(p).is_less(0.1)  # 가장 어두운 끝만 먹 (얇은 테)
	var lit_top := VfxRamp.atlas().get_image().get_pixel(VfxRamp.ATLAS_W - 1, row)
	assert_float(lit_top.v).is_greater(0.85)


func test_underglow_on_dark_ground_ramps() -> void:
	var r := load("res://data/vfx/ramp/waki_deep.tres") as VfxRamp
	var lit := VfxRamp.glow_of(r, 0.15)
	var lit_c := VfxRamp.glow_color_of(r, Color.BLACK)
	assert_float(lit).is_equal(r.lit_glow)  # 밑빛 세짐 (밑빛 → 먹 몸 → 한지 테)
	assert_float(lit_c.v).is_greater(0.5)
	assert_float(VfxRamp.glow_of(load("res://data/vfx/ramp/garden_deep.tres"), 0.0)).is_equal(0.0)  # 밝은 바닥 띠는 그대로


## 빛 테·밑빛은 금빛이 아니다 (12-17 메인: 시마즈·소다·오시와케에 금 테 — 금 = 무력화 전용): 밝은 끝·밑빛은 흰·차가운 빛.
func test_lit_edge_and_underglow_are_not_gold() -> void:
	for p in ["res://data/vfx/ramp/army_waegun.tres", "res://data/vfx/ramp/army_north.tres",
			"res://data/vfx/ramp/waki_deep.tres", "res://data/vfx/ramp/north_deep.tres"]:
		var r := load(p) as VfxRamp
		var cols := PackedColorArray([r.lit_glow_color]) if r.lit_glow > 0.0 else PackedColorArray()
		if r.deep_lit:
			cols.append_array(r.deep_lit.colors)
		for c in cols:
			var warm_gold := c.v > 0.45 and c.s > 0.12 and c.h * 360.0 > 25.0 and c.h * 360.0 < 55.0
			assert_bool(warm_gold).override_failure_message("%s %s h=%.0f s=%.2f" % [p, c, c.h * 360.0, c.s]).is_false()


## 12-24 (메인, 사용자 12-23 "다 너무 시커멓지 않니" · "먹은 얇은 테 5분의 1"): 12-16의 "몸은 먹 그대로"를 바꾼다.
## 군대 색 띠는 가장 어두운 끝(0~0.08)만 먹이고 그 위는 바로 그 군대의 짙은 색 — 정예·중장 공용 기술 그림이 검은 도장으로 보이던 것.
func test_army_ramps_keep_ink_to_a_thin_edge() -> void:
	for p in ["res://data/vfx/ramp/army_waegun.tres", "res://data/vfx/ramp/army_north.tres", "res://data/vfx/ramp/army_garden.tres"]:
		var r := load(p) as VfxRamp
		for g: Gradient in [r.gradient, r.deep, r.deep_lit]:
			if g == null:
				continue
			assert_float(g.sample(0.0).v).override_failure_message(p).is_less(0.1)
			var c := g.sample(0.1)
			assert_float(c.v).override_failure_message(p).is_greater(0.15)  # 먹이 아니라 짙은 색
			assert_float(c.s).override_failure_message(p).is_greater(0.3)

