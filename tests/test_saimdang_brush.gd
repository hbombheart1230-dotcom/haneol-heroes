extends GdUnitTestSuite
## 사임당 붓 연출 (12-16 사용자 승인, 순신·광개토 가+나+라를 화가에 맞게): 그림이 화가 차례로 칠해진다 (한지 → 먹 선 → 색,
## 매화는 가지 먼저 꽃 나중), 붓끝 가는 먹 띠 (칼 대신, 평타에도), 먹 튀김 + 꽃잎 (아껴서), 일렁임 없음. 보라는 사임당 것, 빨강·금빛 없음.

const SA := "res://data/heroes/shin_saimdang.tres"
const YI := "res://data/heroes/yi_sun_sin.tres"


func after_test() -> void:
	StrokeReveal.register(null)  # 판 영웅 차례를 비운다 (다른 묶음에 남지 않게)


func _vfx(hero: HeroData, file: String) -> SkillVfxData:
	for v in FxWarmup.collect([hero])["vfx"]:
		if (v as Resource).resource_path.ends_with(file):
			return v
	return null


func test_painter_order_only_for_saimdang_run() -> void:
	var sa := load(SA) as HeroData
	StrokeReveal.register(sa)
	assert_float(StrokeReveal.paint_rank()).is_greater(0.0)
	assert_float(StrokeReveal.paint_rank()).is_less(0.9)
	var plum := _vfx(sa, "shin_saimdang_plum.tres")
	assert_object(plum).is_not_null()
	var on := StrokeReveal.draw_on_of(plum)
	assert_float(on).is_greater(StrokeReveal.data().draw_on)  # 화가는 천천히 (가지 → 꽃이 보이게)
	assert_bool(StrokeReveal.wants(plum, on * 0.5)).is_true()
	assert_bool(StrokeReveal.wants(plum, on + 0.01)).is_false()
	var canvas := _vfx(sa, "shin_saimdang_canvas.tres")
	assert_float(StrokeReveal.pieces_on(canvas)).is_greater(0.0)  # 두루마리 그림도 칠해진다
	assert_float(StrokeReveal.pieces_on(plum)).is_greater(0.0)  # 매화 조각도
	var f := YiFinisherFrame.get_default()
	var keep := f.swing_cut  # 12-20: 순신 효과 스위치 접음 — 사임당식 띠 값을 빼면 예전 정리판 길
	f.swing_cut = null
	StrokeReveal.register(load(YI) as HeroData)
	assert_float(StrokeReveal.paint_rank()).is_equal(0.0)  # 순신 정리판은 예전 그대로 (모두 함께)
	assert_float(StrokeReveal.pieces_on(canvas)).is_equal(0.0)
	f.swing_cut = keep
	StrokeReveal.register(load(YI) as HeroData)
	f.swing_cut = keep
	assert_float(StrokeReveal.paint_rank()).is_equal_approx(0.6, 0.001)  # 순신 사임당식 (12-18): 사임당 칠 차례


func test_paint_material_follows_run_hero() -> void:
	StrokeReveal.register(load(SA) as HeroData)
	var base := ShaderMaterial.new()
	base.shader = preload("res://shaders/ink_decal.gdshader")
	var m := StrokeReveal.decal_material(base)
	assert_float(float(m.get_shader_parameter("reveal_paint"))).is_equal(StrokeReveal.paint_rank())
	var f := YiFinisherFrame.get_default()
	var keep := f.swing_cut  # 12-20: 순신 효과 스위치 접음 — 사임당식 띠 값을 빼면 예전 정리판 길
	f.swing_cut = null  # 순신 정리판 판 (사임당식은 사임당 칠 차례를 같이 씀, 12-18)
	StrokeReveal.register(load(YI) as HeroData)
	f.swing_cut = keep
	StrokeReveal.sync_paint(m)
	assert_float(float(m.get_shader_parameter("reveal_paint"))).is_equal(0.0)


func test_critter_paints_then_drops_its_material() -> void:
	StrokeReveal.register(load(SA) as HeroData)
	var c: SummonCritter = auto_free(SummonCritter.new())
	c.reveal_time = 0.3
	c.art = load("res://assets/vfx/butterfly.png")
	add_child(c)
	var paint := c.get_child(c.get_child_count() - 1) as Node2D
	assert_object(paint.material).is_not_null()
	assert_float(float((paint.material as ShaderMaterial).get_shader_parameter("paint"))).is_greater(0.0)
	c._age = 0.31
	c._tick_paint()
	await get_tree().process_frame
	assert_bool(is_instance_valid(paint)).is_false()  # 다 그려지면 노드마다 재질을 지워 다시 묶여 그려진다


func test_critter_old_crop_without_painter() -> void:
	StrokeReveal.register(load(YI) as HeroData)
	var c: SummonCritter = auto_free(SummonCritter.new())
	c.reveal_time = 0.3
	c.art = load("res://assets/vfx/butterfly.png")
	var before := c.get_child_count()
	add_child(c)
	assert_int(c.get_child_count()).is_equal(before)


func test_brush_tip_ribbon_on_casts_and_basic() -> void:
	var h: Dictionary = (load(BladeTrailFx.PATH) as BladeTrailData).heroes["shin_saimdang"]
	var slots: Dictionary = h["slots"]
	for k in ["TAP", "DASH", "CHARGE", "COUNTER", "BASIC"]:
		assert_bool(slots.has(k)).override_failure_message(k).is_true()
	assert_float(float(h["blade_share"])).is_less(0.2)  # 붓끝 가는 띠 (칼 폭이 아니라)
	var c: Color = h["color"]
	assert_bool(c.b > c.g and c.r < c.b and c.v < 0.4).is_true()  # 먹 + 사임당 보라 (빨강·금빛 아님)


func test_splatter_and_petals_without_ripple() -> void:
	var d := load(ImpactExtras.PATH) as ImpactExtrasData
	var h: Dictionary = d.heroes["shin_saimdang"]
	assert_bool(bool(h.get("shock", true))).is_false()  # 물 위 물감이 아니면 일렁임 없음
	assert_object(d.petal_tex).is_not_null()
	var pc: Color = h["petal_color"]
	assert_bool(pc.b >= pc.r and pc.b > pc.g).is_true()  # 보랏빛 꽃잎 (빨강·금빛 아님)
	var c: Color = h["color"]
	assert_bool(c.r <= c.b + 0.02 and c.v < 0.35).is_true()
	var p: InkBurstParticles = auto_free(InkBurstParticles.make(d, false, Vector2.RIGHT, pc, 1.0, -1, d.petal_tex))
	assert_object(p.texture).is_same(d.petal_tex)
	var q: InkBurstParticles = auto_free(InkBurstParticles.make(d, false, Vector2.RIGHT, c))
	assert_object(p.process_material).is_same(q.process_material)  # 공정 재질 나눠 씀
