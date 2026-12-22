extends GdUnitTestSuite
## 통째 사라짐 칸 (12-22 묵포공 벌, 공용): 기본값 = 지금 동작 (잡음 갉음), 켠 그림만 VfxWholeFade 층·획 알파.


func test_default_is_now() -> void:
	assert_bool(SkillVfxData.new().whole_fade).is_false()
	assert_bool(ElementStrokeData.new().whole_fade).is_false()
	var dec := VfxDecals.new()
	add_child(dec)
	var d := SkillVfxData.new()
	d.decal = PlaceholderTexture2D.new()
	dec.burst(d, Vector2.ZERO)
	assert_int(dec.count()).is_equal(1)
	assert_object(dec._whole).is_not_null()
	assert_bool((dec._whole.material as ShaderMaterial).get_shader_parameter("whole_fade")).is_true()
	assert_bool((dec.material as ShaderMaterial).get_shader_parameter("whole_fade") == true).is_false()
	dec.queue_free()


func test_echo_layers_keep_whole_fade() -> void:
	var main := SkillVfxData.new()
	main.decal = PlaceholderTexture2D.new()
	main.whole_fade = true
	var fr := BossFxFrame.tier_frame(2)
	var st := fr.staged(main, 2, null, Color(0, 0, 0, 0))
	assert_bool(st.whole_fade).is_true()
	if st.stack:
		for l in st.stack.layers:
			if l and l.has_decal():
				assert_bool(l.whole_fade).is_true()


func test_stroke_whole_fade_fades_by_alpha() -> void:
	var d := ElementStrokeData.new()
	d.body_tex = PlaceholderTexture2D.new()
	d.whole_fade = true
	var fx := ElementStrokeFx.new()
	fx.data = d
	add_child(fx)
	fx._attach()
	assert_float(float((fx.material as ShaderMaterial).get_shader_parameter("tail_dry"))).is_equal(0.0)
	fx._t = d.draw_on + d.hold + d.dry * 0.5
	fx._process(0.0)
	assert_float(fx.modulate.a).is_less(0.9)
	assert_float(float((fx.material as ShaderMaterial).get_shader_parameter("erode"))).is_equal(0.0)
	fx.free()


func test_art_swap_carries_whole_fade() -> void:
	var src := SkillVfxData.new()
	src.decal = PlaceholderTexture2D.new()
	var to := SkillVfxData.new()
	to.decal = PlaceholderTexture2D.new()
	to.whole_fade = true
	var set := BossElementSet.new()
	set.art_swap = {src.decal: to}
	assert_bool(set.swap_art(src).whole_fade).is_true()
	var src2 := SkillVfxData.new()  # 갈아 끼운 사본은 본마다 한 번 만들어 둠 — 새 본으로
	src2.decal = PlaceholderTexture2D.new()
	var plain := SkillVfxData.new()
	plain.decal = PlaceholderTexture2D.new()
	var set2 := BossElementSet.new()
	set2.art_swap = {src2.decal: plain}
	assert_bool(set2.swap_art(src2).whole_fade).is_false()  # 기본 = 지금


func test_whole_fade_draws_one_sheet_not_pieces() -> void:
	var dec := VfxDecals.new()
	add_child(dec)
	var d := SkillVfxData.new()
	d.decal = PlaceholderTexture2D.new()
	d.piece_count = 2
	d.decal_layers = 0
	dec.burst(d, Vector2.ZERO)
	assert_int(dec.count()).is_equal(0)  # 기본 = 지금: 조각으로
	d.whole_fade = true
	dec.burst(d, Vector2.ZERO)
	assert_int(dec.count()).is_equal(1)  # 통째 사라짐: 한 장
	dec.queue_free()
