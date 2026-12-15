extends GdUnitTestSuite
## 기술 모습 성장 (사용자 2026-12-06 '가'): 첫 깸 수 = 단계 (최대 4), 결만 바뀐다 (색 띠·먹 꼬리·붓 번짐·소리 겹).

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const SOUNDS := "res://data/audio/sfx_bank.tres"

var _level_cleared: Dictionary
var _hero_cleared: Dictionary


func before_test() -> void:
	_level_cleared = GameSettings.level_cleared.duplicate(true)
	_hero_cleared = GameSettings.hero_cleared.duplicate(true)
	GameSettings.level_cleared = {}
	GameSettings.hero_cleared = {}
	LookTier.reset()
	LookTier.fresh_hero = &""


func after_test() -> void:
	GameSettings.level_cleared = _level_cleared
	GameSettings.hero_cleared = _hero_cleared
	LookTier.reset()
	LookTier.fresh_hero = &""


func _hero(id: String) -> HeroData:
	return load("res://data/heroes/%s.tres" % id) as HeroData


func test_tier_counts_first_clears_per_stage_and_difficulty_capped_at_four() -> void:
	assert_int(LookTier.of(&"yi_sun_sin")).is_equal(0)
	DifficultyUnlock.mark(&"yi_sun_sin", 0, &"hansan_1592")
	assert_int(LookTier.of(&"yi_sun_sin")).is_equal(1)
	DifficultyUnlock.mark(&"yi_sun_sin", 0, &"hansan_1592")  # 같은 전장·난이도 다시: 그대로
	assert_int(LookTier.of(&"yi_sun_sin")).is_equal(1)
	DifficultyUnlock.mark(&"yi_sun_sin", 1, &"hansan_1592")  # 같은 전장 어려움: +1
	assert_int(LookTier.of(&"yi_sun_sin")).is_equal(2)
	for st in [&"myeongnyang_1597", &"noryang_1598"]:
		DifficultyUnlock.mark(&"yi_sun_sin", 0, st)
	DifficultyUnlock.mark(&"yi_sun_sin", 2, &"hansan_1592")
	assert_int(LookTier.first_clears(&"yi_sun_sin")).is_equal(5)
	assert_int(LookTier.of(&"yi_sun_sin")).is_equal(LookTier.MAX)
	assert_int(LookTier.of(&"sejong")).is_equal(0)  # 영웅마다 따로


func test_rise_line_only_when_tier_goes_up() -> void:
	var yi := _hero("yi_sun_sin")
	var before := LookTier.of(yi.id)
	assert_str(LookTier.rise_line(yi, before)).is_empty()
	DifficultyUnlock.mark(yi.id, 0, &"hansan_1592")
	var line := LookTier.rise_line(yi, before)
	assert_str(line).contains("1단계")
	assert_str(line).contains("물듦")
	assert_str(String(LookTier.fresh_hero)).is_equal("yi_sun_sin")
	before = LookTier.of(yi.id)
	assert_str(LookTier.rise_line(yi, before)).is_empty()  # 그대로면 한 줄 없음


func test_refresh_sets_deep_ramp_row_and_fresh_first_cast_once() -> void:
	var heroes: Array = HEROES.map(func(id: String) -> HeroData: return _hero(id))
	DifficultyUnlock.mark(&"sejong", 0, &"gyeongbokgung_1433")
	LookTier.fresh_hero = &"sejong"
	LookTier.refresh(heroes, heroes[2])
	var sj := (heroes[2] as HeroData).look_growth.ramp
	assert_int(VfxRamp.deep_rows[sj.row]).is_equal(1)
	assert_int(VfxRamp.deep_rows[(heroes[0] as HeroData).look_growth.ramp.row]).is_equal(0)
	assert_int(VfxRamp.atlas_row(sj)).is_equal(sj.row * 2 + 1)
	assert_str(String(LookTier.fresh_hero)).is_empty()  # 판 시작에 넘겨받음
	assert_bool(LookTier.take_fresh(sj)).is_true()
	assert_bool(LookTier.take_fresh(sj)).is_false()  # 한 판에 한 번


func test_decor_adds_layers_by_tier_and_keeps_tier_zero_untouched() -> void:
	var yi := _hero("yi_sun_sin")
	var d := SkillVfxData.new()
	d.ramp = yi.look_growth.ramp
	d.decal = PlaceholderTexture2D.new()
	var want := [0, 0, 1, 2, 3]  # 0·1단계 꾸밈 없음 (1은 색 띠만) · 2 꼬리 · 3 +번짐 · 4 +금선
	for t in 5:
		var sh: VfxInkShadow = auto_free(VfxInkShadow.new())
		LookTier.force(d.ramp.row, t, yi.look_growth)
		LookDecor.burst(sh, d, Vector2.ZERO, 0.0, 200.0, Vector2.RIGHT, 0.5, 1.2)
		assert_int(sh.count()).override_failure_message("tier %d" % t).is_equal(want[t])
	var still: VfxInkShadow = auto_free(VfxInkShadow.new())
	LookDecor.burst(still, d, Vector2.ZERO, 0.0, 200.0, Vector2.ZERO, 0.5, 1.2)
	assert_int(still.count()).is_equal(3)  # 방향 없는 그림: 꼬리는 그림 각도 쪽으로
	d.piece_count = 6  # 조각으로 모이는 그림: 꾸밈 없이 색 띠만
	var pieces: VfxInkShadow = auto_free(VfxInkShadow.new())
	LookDecor.burst(pieces, d, Vector2.ZERO, 0.0, 200.0, Vector2.RIGHT, 0.5, 1.2)
	assert_int(pieces.count()).is_equal(0)
	var item := RenderingServer.canvas_item_create()  # 조각 꾸밈 (VfxPieces.decor): 2 꼬리 · 3 +번짐 · 4 +금선
	var fan := PackedInt32Array([0, 1, 2])
	var pts := PackedVector2Array([Vector2.ZERO, Vector2(100, 0), Vector2(0, 100)])
	var cols := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
	var uvs := PackedVector2Array([Vector2(0.5, 0.5), Vector2(1, 0.5), Vector2(0.5, 1)])
	for t2 in 5:
		LookTier.force(d.ramp.row, t2, yi.look_growth)
		assert_int(LookDecor.piece(d, fan, pts, cols, uvs, Vector2.ZERO, Vector2.UP)).override_failure_message("piece %d" % t2).is_equal(want[t2])
		assert_int(LookDecor.flush(item, d.decal)).override_failure_message("flush %d" % t2).is_equal(want[t2])  # 겹마다 삼각형 하나, 한 번에
	RenderingServer.free_rid(item)
	var plain := SkillVfxData.new()  # 영웅 색 띠 없는 그림 (적·무대): 그대로
	plain.decal = d.decal
	var none: VfxInkShadow = auto_free(VfxInkShadow.new())
	LookDecor.burst(none, plain, Vector2.ZERO, 0.0, 200.0, Vector2.RIGHT, 0.5, 1.2)
	assert_int(none.count()).is_equal(0)


func test_every_hero_has_growth_with_own_ramp_and_a_real_sound() -> void:
	var bank := load(SOUNDS)
	var rows := {}
	for id in HEROES:
		var g := _hero(id).look_growth
		assert_object(g).override_failure_message(id).is_not_null()
		assert_object(g.ramp).override_failure_message(id).is_not_null()
		assert_object(g.ramp.deep).override_failure_message(id).is_not_null()
		assert_bool(rows.has(g.ramp.row)).override_failure_message(id).is_false()
		rows[g.ramp.row] = true
		assert_bool((bank.get("sounds") as Dictionary).has(g.sfx_layer)).override_failure_message(id).is_true()


## 색 기준 (color_benchmark_12-04): 물듦 띠의 밝은 끝은 흰 덩어리가 아니고 (명도 상한), 먹 꼬리·번짐은 어둡다.
func test_deep_ramps_and_ink_follow_color_rules() -> void:
	for id in HEROES:
		var g := _hero(id).look_growth
		var top := g.ramp.deep.colors[g.ramp.deep.colors.size() - 1]
		assert_float(top.get_luminance()).override_failure_message(id).is_less_equal(0.88)
		assert_float(g.tail_color.get_luminance()).override_failure_message(id).is_less(0.15)
		assert_float(g.bleed_color.get_luminance()).override_failure_message(id).is_less(0.15)
		assert_bool(g.rim_color.g > 0.7 and g.rim_color.r > 0.9).override_failure_message(id).is_true()  # 금빛 (인주 아님)


## 꾸밈은 상한을 따로 센다: 4단계 꾸밈이 많아도 본 먹 그림자(광개토 금 띠 밑 등)가 밀려나지 않는다 (검토 지적 1).
func test_decor_does_not_push_out_base_ink_shadows() -> void:
	var sh: VfxInkShadow = auto_free(VfxInkShadow.new())
	var tex := PlaceholderTexture2D.new()
	var cap := maxi(sh.stage.max_ground, 1)
	for i in cap:
		sh.add(tex, Vector2.ZERO, 0.0, 100.0, Color.BLACK, 1.0)
	for i in cap * 5:
		sh.add(tex, Vector2.ZERO, 0.0, 100.0, Color.BLACK, 1.0, 1.0, 0.0, true)
	assert_int(sh.count()).is_equal(cap + cap * VfxInkShadow.DECOR_K)


## 조각으로 모이는 그림이 판 첫 기술이어도 금빛 테가 그 조각에 붙는다 (검토 지적 2).
func test_fresh_rim_reaches_piece_art() -> void:
	var yi := _hero("yi_sun_sin")
	DifficultyUnlock.mark(yi.id, 0, &"hansan_1592")
	DifficultyUnlock.mark(yi.id, 1, &"hansan_1592")  # 2단계
	LookTier.fresh_hero = yi.id
	LookTier.refresh([yi], yi)
	var d := SkillVfxData.new()
	d.ramp = yi.look_growth.ramp
	d.decal = PlaceholderTexture2D.new()
	d.piece_count = 6
	var sh: VfxInkShadow = auto_free(VfxInkShadow.new())
	LookDecor.burst(sh, d, Vector2.ZERO, 0.0, 200.0, Vector2.RIGHT, 0.5, 1.2)
	assert_int(sh.count()).is_equal(0)  # 한 장 꾸밈은 없고
	assert_bool(LookTier.pieces_fresh(d.ramp)).is_true()  # 조각에 금빛 테
	var item := RenderingServer.canvas_item_create()
	var n := LookDecor.piece(d, PackedInt32Array([0, 1, 2]), PackedVector2Array([Vector2.ZERO, Vector2(100, 0), Vector2(0, 100)]),
		PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE]), PackedVector2Array([Vector2(0.5, 0.5), Vector2(1, 0.5), Vector2(0.5, 1)]),
		Vector2.ZERO, Vector2.UP)
	assert_int(LookDecor.flush(item, d.decal)).is_equal(2)
	RenderingServer.free_rid(item)
	assert_int(n).is_equal(2)  # 2단계 꼬리 + 금빛 테


## 번개 줄기 (광개토 낙뢰·뇌진격 등): 1 색 → 짙은 띠 쪽, 2 영웅 먹 그림자, 3 그림자 굵게. 0단계는 그대로.
func test_bolt_style_by_tier() -> void:
	var gw := _hero("gwanggaeto")
	var v := SkillVfxData.new()
	v.ramp = gw.look_growth.ramp
	v.bolt_color = Color(1, 0.9, 0.5, 1)
	LookTier.force(v.ramp.row, 0, gw.look_growth)
	var s0 := LookDecor.bolt_style(v)
	assert_that(s0[0]).is_equal(v.bolt_color)
	assert_float((s0[1] as Color).a).is_equal(0.0)
	LookTier.force(v.ramp.row, 1, gw.look_growth)
	assert_bool((LookDecor.bolt_style(v)[0] as Color).is_equal_approx(v.bolt_color)).is_false()
	LookTier.force(v.ramp.row, 2, gw.look_growth)
	assert_float((LookDecor.bolt_style(v)[1] as Color).a).is_equal_approx(gw.look_growth.tail_alpha, 0.001)
	LookTier.force(v.ramp.row, 3, gw.look_growth)
	assert_float(float(LookDecor.bolt_style(v)[2])).is_greater(v.ink_shadow_width)


## 4단계 표지 (판 밖 결): 4단계에만, 영웅마다 정한 수의 금빛·물빛 붓 점·별 — 모양·크기·판정과 무관.
func test_signature_only_at_tier_four() -> void:
	var pieces: VfxPieces = auto_free(VfxPieces.new())
	for id in HEROES:
		var g := _hero(id).look_growth
		var d := SkillVfxData.new()
		d.ramp = g.ramp
		assert_int(g.sig_count).override_failure_message(id).is_greater(0)
		for t in 5:
			LookTier.force(g.ramp.row, t, g)
			var n := LookDecor.signature(pieces, d, Vector2.ZERO, 200.0)
			assert_int(n).override_failure_message("%s %d" % [id, t]).is_equal(g.sig_count if t >= 4 else 0)
		if g.sig_ink:  # 먹 표지 (밝은 종이 바탕): 짙은 먹, 붉지 않게
			assert_float(g.sig_color.get_luminance()).override_failure_message(id).is_less(0.2)
			assert_bool(g.sig_color.r < g.sig_color.b + 0.08).override_failure_message(id).is_true()
		else:
			assert_bool(g.sig_color.r > g.sig_color.b + 0.3 or g.sig_color.b > g.sig_color.r).override_failure_message(id).is_true()  # 금빛 또는 물빛 (붉은 인주 아님)
			assert_float(g.sig_color.get_luminance()).override_failure_message(id).is_greater(0.55)  # 밝은 표지 (순신 12-15 쪽빛으로 낮춤 뒤에도 바탕 위에 보이게)
	assert_bool(_hero("shin_saimdang").look_growth.sig_ink).is_true()  # 사임당만 먹 표지 (사용자 12-06)
	var p3: VfxPieces = auto_free(VfxPieces.new())
	var gi := _hero("shin_saimdang").look_growth
	var di := SkillVfxData.new()
	di.ramp = gi.ramp
	LookTier.force(gi.ramp.row, 4, gi)
	LookDecor.signature(p3, di, Vector2.ZERO, 200.0)
	assert_int(p3.sig_count()).is_equal(gi.sig_count)
	assert_int(p3.ink_sig_count()).is_equal(gi.sig_count)
	# 표지는 눈금 빛과 따로 담긴다: 4단계 표지를 여러 번 놓아도 눈금 빛(상한 max_ticks)은 그대로 (검토: 세종 별 여러 번이 해시계 눈금을 밀어냄)
	var p2: VfxPieces = auto_free(VfxPieces.new())
	var gs := _hero("sejong").look_growth
	var ds := SkillVfxData.new()
	ds.ramp = gs.ramp
	LookTier.force(gs.ramp.row, 4, gs)
	for k in 12:
		p2.glint(Vector2(k, 0), 10.0, Color.WHITE, true)
	for k in 3:
		LookDecor.signature(p2, ds, Vector2.ZERO, 200.0)
	assert_int(p2.glint_count()).is_equal(12)
	assert_int(p2.sig_count()).is_equal(mini(gs.sig_count * 3, VfxPieces.SIG_CAP))


## 군대 색 띠(대장·정예 그림)는 영웅 성장을 따르지 않는다: 와키 waki_deep은 row 0(순신)이어도 순신 4단계 금빛 테·겹이 붙지 않음 (검토 12-15).
func test_army_ramps_ignore_hero_growth() -> void:
	var yi := _hero("yi_sun_sin")
	LookTier.force(0, LookTier.MAX, yi.look_growth)
	for p in ["res://data/vfx/ramp/waki_deep.tres", "res://data/vfx/ramp/army_waegun.tres"]:
		var r := load(p) as VfxRamp
		assert_int(LookTier.tier_for(r)).override_failure_message(p).is_equal(0)
		assert_object(LookTier.growth_for(r)).override_failure_message(p).is_null()
		LookTier.fresh_pieces_until(r, 5.0)
		assert_bool(LookTier.pieces_fresh(r)).override_failure_message(p).is_false()
	assert_object(LookTier.growth_for(yi.look_growth.ramp)).is_not_null()  # 순신 제 띠는 그대로
