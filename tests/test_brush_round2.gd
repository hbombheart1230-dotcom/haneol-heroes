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
	assert_vector((p.dot as AtlasTexture).region.size).is_equal(InkPaint.DOT.get_size())  # 같은 먹 방울 (아틀라스 칸)


## 붓 입자 그림은 모두 한 아틀라스의 칸, 원본 해상도 그대로 (2026-12-03: 그림마다 따로면 섞일 때 호출이 그림 수만큼).
func test_brush_parts_share_one_atlas_at_full_size() -> void:
	var p := VfxTextures.parts()
	var atlas: Texture2D = (p.dot as AtlasTexture).atlas
	var src := {"dot": "brush_dot", "splat": "brush_splat", "shard": "brush_line", "petal": "brush_crescent", "star": "star_burst"}
	for k: String in src:
		var t := p.get(k) as AtlasTexture
		assert_object(t).override_failure_message(k).is_not_null()
		assert_object(t.atlas).override_failure_message(k).is_same(atlas)
		assert_bool(t.filter_clip).override_failure_message(k + ": 이웃 칸 번짐").is_true()
		var orig := load("res://assets/vfx/%s.png" % src[k]) as Texture2D
		assert_vector(t.region.size).override_failure_message(k).is_equal(orig.get_size())
	assert_object((p.glow as AtlasTexture).atlas).is_same(atlas)


## 뒤집힌 번개 마디(h < 0)도 줄기 가운데(y 0)에 걸린다 (음수 크기는 자리 그대로, 검토: 홀수 가닥이 옆으로 밀리던 것).
func test_flipped_bolt_stays_centred_on_the_strand() -> void:
	var layer: HitImpactLayer = auto_free(HitImpactLayer.new())
	for h in [20.0, -20.0]:
		layer._bolt.clear()
		layer._bolt_piece(Vector2.ZERO, Vector2(100, 0), h, Color.WHITE, Color.BLACK, 1.0)
		var pts := layer._bolt.points
		for q in [4, 8]:  # 금빛 겹·심 겹 (먹 테는 0~3)
			var lo := minf(minf(pts[q].y, pts[q + 1].y), minf(pts[q + 2].y, pts[q + 3].y))
			var hi := maxf(maxf(pts[q].y, pts[q + 1].y), maxf(pts[q + 2].y, pts[q + 3].y))
			assert_float(lo + hi).override_failure_message("h %s layer %d" % [h, q]).is_equal_approx(0.0, 0.01)
		assert_bool(layer._bolt.uvs[4].y > layer._bolt.uvs[7].y).is_equal(h < 0.0)  # 뒤집힘은 그림 좌표로
	layer._bolt.clear()


## 아틀라스 칸(AtlasTexture)은 draw_texture_rect로 그리는 입자(part_art)에만: 그림(decal)은 조각 그리기가 텍스처 RID에 0~1 UV를 써서
## 칸이 아니라 아틀라스 전체가 그려진다 (vfx_pieces_draw.gd). 걸음 먼지·연기는 같은 아틀라스라 입자끼리 묶인다.
func test_atlas_regions_only_feed_particles() -> void:
	var found := 0
	for dir_path in ["res://data/vfx/", "res://data/vfx/skill/", "res://data/vfx/stage/", "res://data/vfx/step/"]:
		for fn in DirAccess.get_files_at(dir_path):
			if not fn.ends_with(".tres"):
				continue
			var d := load(dir_path + fn) as SkillVfxData
			if d == null:
				continue
			assert_bool(d.decal is AtlasTexture).override_failure_message(dir_path + fn + ": decal이 아틀라스 칸").is_false()
			for t in d.part_art:
				if t is AtlasTexture:
					found += 1
	assert_int(found).is_greater_equal(7)  # 걸음 먼지 넷·연기·넘어가기 둘
