extends GdUnitTestSuite
## Codex 붓 그림 2차 (2026-12-03): 맞음 충격 심·방울·튐·번개, 내려치기 과녁, 겨눔 화살촉, 고리·곧은 획이 붓 그림.
## 전투 화면 기본 도형 금지 (원·선) — 그리기 호출은 겹마다 한 번 그대로 (InkBatch 그림 묶음).


func after_test() -> void:
	VfxTextures._parts = null


func test_new_brush_art_is_in_assets() -> void:
	for tex: Texture2D in [InkPaint.DOT, InkPaint.BOLT, InkPaint.ARROW_HEAD, InkPaint.STROKE, InkPaint.RING]:
		assert_object(tex).is_not_null()
		assert_str(tex.resource_path).starts_with("res://assets/vfx/")


## 원·선 대신 그림 도장만 쓴다 (원 그리기·곧은 선 묶음이 코드에 남지 않음).
func test_hit_impact_and_slam_mark_have_no_plain_shapes() -> void:
	var hit := FileAccess.get_file_as_string("res://scripts/fx/hit_impact_layer.gd")
	for bad in [".circle(", ".line(", ".quad(", "draw_circle", "draw_line", "draw_arc"]:
		assert_bool(hit.contains(bad)).override_failure_message("hit_impact_layer: " + bad).is_false()
	var art := FileAccess.get_file_as_string("res://scripts/combat/enemy_art.gd")
	var mark := art.substr(art.find("static func _slam_mark"), 600)
	for bad in ["draw_circle", "draw_arc"]:
		assert_bool(mark.contains(bad)).override_failure_message("_slam_mark: " + bad).is_false()


## 다섯 모양 × 1~3타가 붐빌 때·아닐 때 모두 그려져도 오류 없이 끝나고 웅덩이는 비워진다.
func test_every_style_draws_and_expires() -> void:
	var layer: HitImpactLayer = auto_free(HitImpactLayer.new(load("res://data/feel/hit_impact.tres") as HitImpactData))
	add_child(layer)
	for style in [HitImpactLayer.Style.INK, HitImpactLayer.Style.WATER, HitImpactLayer.Style.THUNDER,
			HitImpactLayer.Style.GOLD, HitImpactLayer.Style.PETAL]:
		for step in [1, 2, 3]:
			layer.add(Vector2(40 * step, 30 * style), Vector2.RIGHT, step, Color(0.9, 0.5, 0.3), style)
	layer.add_spark(Vector2.ZERO)
	await await_idle_frame()
	await await_idle_frame()
	assert_int(layer.active_count()).is_greater(0)
	layer._process(5.0)
	assert_int(layer.active_count()).is_equal(0)


## 붓 그림이 회색이라 물들이면 어두워지는 만큼 데이터 값(lift)으로 밝힌다. 투명도는 그대로.
func test_brush_particles_are_lifted_by_data() -> void:
	var p := VfxTextures.parts()
	assert_float(p.lift).is_greater(1.0)
	var c := p.lifted(Color(0.6, 0.4, 0.2, 0.5))
	assert_float(c.r).is_equal_approx(0.6 * p.lift, 0.001)
	assert_float(c.a).is_equal(0.5)
	assert_float(VfxBrushParts.new().lifted(Color(0.6, 0.4, 0.2)).r).is_equal_approx(0.6, 0.001)  # 기본 1 = 그대로
	assert_str(p.dot.resource_path).is_equal(InkPaint.DOT.resource_path)
