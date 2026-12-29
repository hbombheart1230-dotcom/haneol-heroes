extends GdUnitTestSuite
## 띠뿐인 당기기의 등급 (37, StripWeight)과 당김 길(RoadFx)·맞춤 고리 획(ring_fit)의 등급.


var _mode: int


func before_test() -> void:
	_mode = SkillGrowthData.mode


func after_test() -> void:
	SkillGrowthData.mode = _mode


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
			var edge := StripWeight.again_w(w, judged) * StripWeight.PAINTED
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
		if tier == 3:  # 둘째 가닥: 거꾸로 흔들리고, 짧고 가늘다 (옆에 놓인 복사가 아님)
			var one: Dictionary = dec._strips[0]
			var two: Dictionary = dec._strips[1]
			assert_float(float(two["flip"])).is_equal(-1.0)
			assert_bool(one.has("flip")).is_false()
			assert_float(float(two["w"])).is_less(float(one["w"]) * 0.8)
			assert_float((two["a"] as Vector2).distance_to(two["b"])).is_less((one["a"] as Vector2).distance_to(one["b"]) * 0.9)
			assert_float(absf((two["a"] as Vector2).x)).is_less(0.01)  # 같은 가운데 줄에서 감긴다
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


## 이 등급의 고리 획 폭들 (난이도 mode).
func _ring(s: ElementStrokeData, tier: int, mode: int, r: float, heavy: bool = true) -> Array[ElementStrokeFx]:
	var root: Node2D = auto_free(Node2D.new())
	add_child(root)
	SkillGrowthData.mode = mode
	VfxRng.seed_for_test(7)
	return ElementStrokeFx.ring(root, s, Vector2.ZERO, Vector2.DOWN, r, 0.0, tier, 1.0, heavy)


## 판정 끝에 맞춘 고리 획은 어려움에서 굵어져도 바깥이 판정 끝 안.
func test_fitted_ring_grows_inside_the_circle() -> void:
	var s := (load("res://data/vfx/element/elite/chochungdo.tres") as EliteBrushData).slam
	for step: Vector2i in [Vector2i(1, 2), Vector2i(2, 3)]:
		var lo := _ring(s, step.x, 0, 120.0)[0]
		var hi := _ring(s, step.y, 1, 120.0)[0]
		assert_float(hi.width).is_greater(lo.width * 1.05)
		assert_float(hi.radius * hi.spiral_out + hi.width * maxf(s.grow, 1.0) * 0.5).is_less_equal(120.5)


## 보통(정예 1·중장 2·대장 3·필살 4)의 폭은 37 전과 똑같다: 굵기 배율을 판정 밖 15%까지로 막던 셈 그대로 (맞춤 고리 획을 쓰는 모든 자료).
func test_normal_width_is_what_it_was() -> void:
	var w := FxWeightData.data()
	var seen := 0
	for s: ElementStrokeData in _fitted():
		for tier in [1, 2, 3, 4]:
			for r: float in [84.0, 120.0, 190.0, 260.0]:
				var got := _ring(s, tier, 0, r)
				var bare := s.duplicate() as ElementStrokeData  # 등급 배율 전의 폭: 같은 주사위, 획 수만 맞춤
				var n := s.strokes(tier) + w.again(tier)
				bare.strokes_by_tier = PackedInt32Array([n, n, n, n, n])
				var plain := _ring(bare, tier, 0, r, false)
				assert_int(got.size()).is_equal(plain.size())
				for i in got.size():
					var px := plain[i].width
					var was := px * w.capped(w.line_k(tier), r * s.ring_span.y, px * maxf(s.grow, 1.0) * 0.5, r)
					assert_float(got[i].width).is_equal_approx(was, 0.01)
					seen += 1
	assert_int(seen).is_greater(100)


## 저장소에서 ring_fit을 쓰는 획 자료 전부.
func _fitted() -> Array[ElementStrokeData]:
	var out: Array[ElementStrokeData] = []
	for dir in ["res://data/vfx/element", "res://data/vfx/element/elite"]:
		for file in DirAccess.get_files_at(dir):
			var res := load("%s/%s" % [dir, file.trim_suffix(".remap")]) if file.trim_suffix(".remap").ends_with(".tres") else null
			if res == null:
				continue
			for p in res.get_property_list():
				var v: Variant = res.get(p["name"])
				if v is ElementStrokeData and v.ring_fit and not out.has(v):
					out.append(v)
	assert_int(out.size()).is_greater(4)
	return out
