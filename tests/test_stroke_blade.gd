extends GdUnitTestSuite
## 붓 획 그어짐(가)·칼끝 먹 띠(나) (12-16 사용자 고름): 들어 있는 영웅만, 진행·마름이 수명 따라 간다.


func after_test() -> void:
	StrokeReveal.enabled = true
	BladeTrailFx.enabled = true


func test_progress_reaches_full_at_draw_on() -> void:
	assert_float(StrokeReveal.progress(0.0, 0.08)).is_equal(0.0)
	assert_float(StrokeReveal.progress(0.08, 0.08)).is_equal_approx(1.0, 0.0001)
	assert_float(StrokeReveal.progress(0.04, 0.08)).is_greater(0.5)  # 빨리 그어지고 끝에서 느려진다


func test_tool_switch_off_attaches_nothing() -> void:
	StrokeReveal.enabled = false
	BladeTrailFx.enabled = false
	var n: Node2D = auto_free(Node2D.new())
	StrokeReveal.attach(n)
	assert_object(n.material).is_null()
	assert_object(BladeTrailFx.attach(n, n, null, &"yi_sun_sin")).is_null()


func test_trail_only_for_listed_heroes() -> void:
	var d := load(BladeTrailFx.PATH) as BladeTrailData
	assert_bool(d.heroes.has("yi_sun_sin") and d.heroes.has("gwanggaeto")).is_true()
	var n: Node2D = auto_free(Node2D.new())
	assert_object(BladeTrailFx.attach(n, n, null, &"sejong")).is_null()


func test_decal_reveal_only_for_registered_hero_art() -> void:
	var hero := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	StrokeReveal.register(hero)
	var some: SkillVfxData = FxWarmup.collect([hero])["vfx"][0]
	assert_bool(StrokeReveal.wants(some, 0.0)).is_true()
	assert_bool(StrokeReveal.wants(some, StrokeReveal.data().draw_on + 0.01)).is_false()  # 칠함이 끝나면 보통 층
	assert_bool(StrokeReveal.wants(SkillVfxData.new(), 0.0)).is_false()


func test_reveals_then_dries_over_life() -> void:
	var n: Node2D = auto_free(Node2D.new())
	StrokeReveal.attach(n)
	var m := n.material as ShaderMaterial
	assert_object(m).is_not_null()
	StrokeReveal.update(n, 0.02, 0.6)
	assert_float(float(m.get_shader_parameter("reveal"))).is_less(1.0)
	assert_float(float(m.get_shader_parameter("erode"))).is_equal(0.0)
	StrokeReveal.update(n, 0.55, 0.6)
	assert_float(float(m.get_shader_parameter("reveal"))).is_equal_approx(1.0, 0.0001)
	assert_float(float(m.get_shader_parameter("erode"))).is_greater(0.5)


func test_blade_colours_are_not_red_or_gold() -> void:
	var d := load(BladeTrailFx.PATH) as BladeTrailData
	assert_bool(d.color.b > d.color.r).is_true()  # 쪽빛 (빨강·금빛이 아님)
	for h: Dictionary in d.heroes.values():
		var c: Color = h.get("color", d.color)
		assert_bool(c.r <= c.b + 0.02 and c.v < 0.6).is_true()  # 먹·쪽빛
	assert_bool((d.heroes["yi_sun_sin"] as Dictionary).has("tip")).is_true()


func test_yi_trail_matches_wave_ramp() -> void:
	# 사용자 12-16 '색만 조금 파도들이랑 맞춰줘': 몸 = 파도 색띠(깊은 물듦) 가운데, 가장자리 = 짙은 쪽. 빛나지 않는 먹.
	var h: Dictionary = (load(BladeTrailFx.PATH) as BladeTrailData).heroes["yi_sun_sin"]
	var g: Gradient = (load("res://data/vfx/ramp/yi_sun_sin.tres") as VfxRamp).deep
	var body: Color = h["color"]
	var edge: Color = h["edge"]
	assert_float(absf(body.h - g.sample(0.45).h)).is_less(0.03)
	assert_bool(body.v > g.sample(0.3).v and body.v < g.sample(0.6).v).is_true()
	assert_float(absf(edge.h - g.sample(0.15).h)).is_less(0.03)
	assert_bool(edge.v < g.sample(0.3).v).is_true()
