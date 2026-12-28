extends GdUnitTestSuite
## 띠뿐인 당기기의 등급 (37, StripWeight)과 당김 길(RoadFx)·맞춤 고리 획(ring_fit)의 등급.


func _band(width: float) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.PULL
	d.length = 420.0
	d.width = width
	return d


func _plan(d: EnemyAttackData, tier: int, normal: int, impact: SkillVfxData = null) -> Dictionary:
	var p := EnemyAttackFx.plan(EnemyFxSet.Slot.STRIKE, d, Vector2.ZERO, Vector2(0, 1000), Vector2.DOWN)
	StripWeight.mark(p, d, impact, EnemyFxSet.new(), tier, normal)
	return p


func test_normal_is_unchanged_and_hard_marks_one_more() -> void:
	assert_bool(_plan(_band(90), 2, 2).has(StripWeight.AGAIN)).is_false()
	assert_bool(_plan(_band(90), 3, 3).has(StripWeight.AGAIN)).is_false()
	assert_float(_plan(_band(90), 3, 2)[StripWeight.AGAIN]).is_equal(90.0)
	assert_bool(_plan(_band(90), 3, 2, SkillVfxData.new()).has(StripWeight.AGAIN)).is_false()


## 더 긋는 줄의 칠해진 끝은 판정 폭의 15% 밖을 넘지 않는다 (예고 띠).
func test_extra_stroke_stays_inside_the_telegraph() -> void:
	for judged: float in [40.0, 70.0, 90.0, 150.0]:
		for w: float in [judged * 0.5, judged * 1.5, judged * 4.0]:
			var edge := judged * StripWeight.SIDE + StripWeight.again_w(w, judged) * StripWeight.PAINTED
			assert_float(edge).is_less_equal(judged * 0.5 * FxWeightData.data().over_max + 0.01)


func test_hard_draws_two_strips_and_stays_longer() -> void:
	var feel := Feedback.feel_data()
	var v := SkillVfxData.new()
	v.strip = PlaceholderTexture2D.new()
	var life := []
	for tier in [2, 3]:
		var dec: VfxDecals = auto_free(VfxDecals.new(feel))
		add_child(dec)
		StripWeight.draw(dec, v, _plan(_band(90), tier, 2), 135.0)
		assert_int(dec.strip_count()).is_equal(1 if tier == 2 else 2)
		assert_float(float(dec._strips[0]["w"])).is_equal(135.0)  # 본 띠의 폭은 그대로
		life.append(float(dec._strips[0]["life"]))
	assert_float(life[1] - life[0]).is_equal_approx(FxWeightData.data().finish_hold, 0.001)


## 대장 붓 띠(죽림공 붙잡기)도 같은 만큼 더 머물고, 그어지는 때는 그대로.
func test_boss_brush_strip_holds_longer() -> void:
	var sw := load("res://data/vfx/element/boss_brush_swing.tres") as SwingStripData
	var out := StripWeight.held(sw)
	assert_float(out.life() - sw.life()).is_equal_approx(FxWeightData.data().finish_hold, 0.001)
	assert_float(out.draw).is_equal(sw.draw)


func test_hook_road_grows_only_on_hard() -> void:
	var r := load("res://data/vfx/road/murongxi_pull.tres") as RoadFxData
	var n: RoadFx = auto_free(RoadFx.make(r, 480.0, 103.5, 0.0))
	n.heavier(3)
	assert_float(n.bold).is_equal(1.0)
	assert_int(n.winds).is_equal(RoadFx.WINDS)
	n.heavier(4)
	assert_float(n.bold).is_greater(1.1)
	assert_int(n.winds).is_equal(RoadFx.WINDS + 1)


## 판정 끝에 맞춘 고리 획은 굵어져도 바깥이 판정 끝 안.
func test_fitted_ring_grows_inside_the_circle() -> void:
	var root: Node2D = auto_free(Node2D.new())
	add_child(root)
	var s := (load("res://data/vfx/element/elite/chochungdo.tres") as EliteBrushData).slam
	var was := -1.0
	for tier in [1, 2, 3]:
		VfxRng.seed_for_test(7)
		var fx := ElementStrokeFx.ring(root, s, Vector2.ZERO, Vector2.DOWN, 120.0, 0.0, tier)[0]
		assert_float(fx.width).is_greater(was)
		assert_float(fx.radius * fx.spiral_out + fx.width * maxf(s.grow, 1.0) * 0.5).is_less_equal(120.5)
		was = fx.width
