extends GdUnitTestSuite
## 광개토 효과 사임당식 (12-20 사용자 '응', GwBrush): 0.24초 칠함 곡선, 치는 순간 정점 (1.0 → 1.35), 꼬리부터 마름,
## 먹 → 색 → 빛. 꺾인 줄(add_bolt)·곧은 줄(add_slash) 대신 붓획. 판정 값은 그대로 (그림만).

const HERO := "res://data/heroes/gwanggaeto.tres"


func _hero() -> HeroData:
	return ResourceLoader.load(HERO, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData


func after_test() -> void:
	StrokeReveal.register(null)


func test_brush_values_are_saimdang() -> void:
	var g := GwBrushData.get_default()
	assert_bool(GwBrush.on()).is_true()
	assert_float(g.swing.draw).is_equal(0.24)
	assert_float(g.swing.peak_at).is_equal(1.0)  # 다 그은 순간 = 치는 순간
	assert_float(g.swing.swell.x).is_equal_approx(1.0 / 1.35, 0.01)  # 굵기 1.0 → 1.35배
	assert_float(g.swing.head_round).is_greater(0.0)  # 붓끝 머리
	assert_float(g.swing.ink_peak).is_less(0.6)  # 무거움 > 밝음: 순신보다 빛을 아낌
	assert_float(g.draw).is_equal(0.24)
	assert_float(g.grow).is_equal(1.35)
	assert_object(g.bolt_tex).is_not_null()
	assert_object(g.line_tex).is_not_null()


func test_decals_paint_like_saimdang() -> void:
	var p: Dictionary = StrokeReveal.data().paint["gwanggaeto"]
	assert_float(float(p["draw_on"])).is_equal(0.24)
	assert_float(float(p["grow"])).is_equal(1.35)
	assert_float(float(p["rank"])).is_equal(0.6)  # 먹 → 색 → 빛
	var h := _hero()
	StrokeReveal.register(h)
	var v := h.kit.charge.vfx_impact
	assert_bool(StrokeReveal.owns(v)).is_true()
	assert_float(StrokeReveal.draw_on_of(v)).is_equal(0.24)
	assert_float(StrikePeak.grow_of(v, 1.0)).is_equal(1.35)


func test_other_heroes_keep_their_grow() -> void:
	var h := load("res://data/heroes/shin_saimdang.tres") as HeroData
	StrokeReveal.register(h)
	var v := h.kit.tap.vfx_impact
	assert_float(StrikePeak.grow_of(v, 1.2)).is_equal(1.2)  # 사임당 칠함 값엔 grow 없음 → 그림 값 그대로


func test_strike_peaks_on_the_hit() -> void:
	assert_float(GwBrush.lead(0.26)).is_equal_approx(0.02, 0.0001)  # 정복자 쾅 0.26초: 0.02초부터 그어짐
	assert_float(GwBrush.lead(0.1)).is_equal(0.0)


func test_sky_bolts_are_brush_not_lines() -> void:
	var k := _hero().kit
	for s: SkillDef in [k.charge, k.dash, k.counter]:
		assert_int(s.vfx_impact.bolt_from_stage).override_failure_message(String(s.id)).is_equal(99)  # 꺾인 줄 끔
	var g := GwBrushData.get_default()
	assert_int(int(g.sky_from["conqueror"])).is_equal(3)  # 예전 3단계부터 그대로
	assert_int(int(g.sky_from["lightning"])).is_equal(0)
	assert_object(_hero().dash_trail.brush).is_not_null()


func test_thunder_path_paints_all_pieces() -> void:
	var t := _hero().kit.dash as ThunderTrailSkill
	var ctx := SkillContext.new()
	ctx.skill = t
	# 줄기 띠 · 길 붓 번개 · 가는 번개 · 길 끝 하늘 벼락 (띠 빛 벼락은 fx 층이 있을 때만)
	assert_int(GwBrush.thunder_path(ctx, t, Vector2.ZERO, Vector2(0, -300), 0.4)).is_equal(4)


func test_node_swells_to_the_hit_edge() -> void:
	var n: Node2D = auto_free(Node2D.new())
	add_child(n)
	GwBrush.swell(n)
	assert_vector(n.scale).is_equal_approx(Vector2.ONE / 1.35, Vector2(0.01, 0.01))  # 다 부푼 끝 = 판정 끝
	var m: Node2D = auto_free(Node2D.new())
	add_child(m)
	GwBrush.swell(m, false)
	assert_vector(m.scale).is_equal_approx(Vector2.ONE, Vector2(0.01, 0.01))


func test_judgement_untouched() -> void:
	var k := _hero().kit
	assert_float((k.counter as ConquerorSkill).radius).is_equal(250.0)
	assert_int((k.counter as ConquerorSkill).damage).is_equal(70)
	assert_float((k.dash as ThunderTrailSkill).width).is_equal(110.0)
	assert_float((k.tap as QuakeSkill).radius).is_equal(180.0)
