extends GdUnitTestSuite
## 그림 없이 그리는 쓸기 (12-23): 바깥 끝 = 판정 끝, 길 = 판정 부채, 그려짐 → 머묾 → 삭음, 그림 파일을 안 쓴다.

const SODA := preload("res://data/vfx/flow/soda_sweep.tres")


func _fx(side: float = 1.0) -> FlowRibbonFx:
	var parent := auto_free(Node2D.new()) as Node2D
	add_child(parent)
	return FlowRibbonFx.cone(parent, SODA, Vector2(30, 40), Vector2.DOWN, 310.0, 140.0, side)


func test_mesh_is_the_hit_fan() -> void:
	var fx := _fx()
	for i in 21:
		var s := i / 20.0
		assert_float(fx.at(s, 1.0).length()).is_equal_approx(310.0, 0.01)
		assert_float(fx.at(s, 0.0).length()).is_equal_approx(310.0 * (1.0 - SODA.thick), 0.01)
		assert_float(absf(rad_to_deg(fx.at(s, 1.0).angle()))).is_less_equal(70.01)
	assert_float(rad_to_deg(fx.at(0.0, 1.0).angle())).is_equal_approx(-70.0, 0.01)
	assert_float(rad_to_deg(_fx(-1.0).at(0.0, 1.0).angle())).is_equal_approx(70.0, 0.01)
	assert_bool(fx.z_as_relative).is_false()


func test_draws_then_holds_then_burns() -> void:
	assert_float(FlowRibbonFx.at_time(SODA, 0.0).x).is_greater(0.25)  # 맞는 칸에 이미 보인다
	assert_float(FlowRibbonFx.at_time(SODA, SODA.draw).x).is_equal(1.0)
	assert_float(FlowRibbonFx.at_time(SODA, SODA.draw * 0.5).x).is_greater(0.95)  # 처음에 확, 끝에서 눌러앉음
	assert_float(FlowRibbonFx.at_time(SODA, SODA.draw * 0.8).y).is_equal(0.0)
	assert_float(FlowRibbonFx.at_time(SODA, SODA.life()).y).is_equal_approx(1.0, 0.001)
	assert_float(SODA.life()).is_between(0.5, 0.7)  # 광폭의 거듭 쓸기에서 앞 자국이 다음 칼 전에 사라진다 (12-25 "저 큰 폭풍 뭐야?")


func test_no_picture_file() -> void:
	for p in SODA.palette.get_property_list() + SODA.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			assert_str(String(p["class_name"])).is_not_equal("Texture2D")
	var names: Array = FlowRibbonFx.SHADER.get_shader_uniform_list().map(func(u: Dictionary) -> String: return String(u["name"]))
	assert_array(names).contains(["head", "burn", "flow", "noise_tex"])  # 읽히는 셰이더
	assert_object((_fx().material as ShaderMaterial).get_shader_parameter("noise_tex")).is_same(InkNoise.texture())  # 새 잡음을 안 만든다


func test_soda_sweep_uses_it() -> void:
	assert_object((load("res://data/vfx/enemy/tsushima_fx.tres") as EnemyFxSet).element.cone_flow).is_same(SODA)


## 결은 끝까지 앞으로만 흐른다. 소다의 쓸기는 바닥에 잿빛 결을 안 남기고(12-25) 다른 대장은 남긴다. 대장의 베기는 판정 부채를 깊이 채운다.
func test_flow_trace_and_depth() -> void:
	var last := -1.0
	for i in 60:
		var k := FlowRibbonFx.at_time(SODA, i * 0.02)
		assert_float(k.w).is_greater(last)
		last = k.w
	assert_float(SODA.trace_a).is_equal(0.0)
	assert_float((load("res://data/vfx/flow/soda_pilsal_sweep.tres") as PilsalSweepData).ribbon.trace_a).is_equal(0.0)
	assert_float(SODA.palette.ash_light.s).is_greater(0.6)  # 삭는 색도 불빛: 흰 줄·잿빛 줄로 남지 않는다
	var axe := load("res://data/vfx/flow/galdahap_axe.tres") as FlowRibbonData
	assert_float(FlowRibbonFx.at_time(axe, axe.draw + axe.dry).z).is_less(0.8)
	for f: String in ["soda_sweep", "galdahap_axe"]:
		var d := load("res://data/vfx/flow/%s.tres" % f) as FlowRibbonData
		assert_float(d.thick).is_greater_equal(0.5)
		assert_int(d.debris.shards + d.debris.sparks).is_between(6, 10)


## 끝에서 튀는 조각은 칼이 멈출 때 나오고 띠의 끝 쪽에 있다.
func test_debris_bursts_where_the_blade_stops() -> void:
	for side: float in [1.0, -1.0]:
		var fx := _fx(side)
		var s := fx.get_child(0) as FlowShards
		assert_float(s.wait).is_greater(0.05)
		assert_float(s.position.distance_to(fx.at(1.0, 0.7))).is_less(80.0)


## 섞은 것 (12-23): 그림 조각은 하나, 잠깐, 작게 — 주인공은 띠. 이미 있는 그림만 쓴다.
func test_mix_piece_is_small_and_brief() -> void:
	var mix := load("res://data/vfx/flow/galdahap_axe_mix.tres") as FlowRibbonData
	assert_object((load("res://data/vfx/flow/galdahap_axe.tres") as FlowRibbonData).piece).is_null()
	assert_float(mix.piece.time).is_less_equal(0.15)
	assert_float(mix.piece.size).is_less_equal(0.8)
	assert_str(mix.piece.art.resource_path).is_equal("res://assets/vfx/enemy/galdahap_hero/slam.png")
	var parent := auto_free(Node2D.new()) as Node2D
	add_child(parent)
	var fx := FlowRibbonFx.cone(parent, mix, Vector2.ZERO, Vector2.DOWN, 220.0, 110.0, 1.0)
	var p := fx.get_child(0) as FlowPieceFx
	assert_bool(p.visible).is_false()
	p._process(mix.piece.wait + 0.01)
	assert_bool(p.visible).is_true()
	assert_float(p.position.length() + 220.0 * mix.piece.size * 0.5).is_less(220.0 * 1.12)  # 판정 끝 둘레에서 뜯겨 끝난다
	p._process(mix.piece.time)
	assert_bool(p.is_queued_for_deletion()).is_true()


## 판정 밖은 옅은 가루만 (12-23): 몸 그물의 끝은 그대로 판정 끝이고, 가루를 쓰는 자료만 그물이 넓어진다.
func test_halo_only_where_asked() -> void:
	assert_float(SODA.halo).is_equal(0.0)
	assert_float((load("res://data/vfx/flow/galdahap_axe_mix.tres") as FlowRibbonData).halo).is_greater(0.0)
	assert_object((load("res://data/vfx/element/galdahap_snow.tres") as BossElementSet).cone_flow).is_null()  # 아직 게임은 지금 그림
	var m := _fx().material as ShaderMaterial
	assert_float((m.get_shader_parameter("halo") as Vector2).y).is_equal(0.0)
