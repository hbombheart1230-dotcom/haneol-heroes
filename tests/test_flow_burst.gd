extends GdUnitTestSuite
## 그림 없이 그리는 터짐 (12-23): 네모 = 판정 지름, 조각은 포물선으로 날아 한 번 튕기고 멈춘다, 판정 원 안. 쓸기와 같은 색 벌.

const JAR := preload("res://data/vfx/flow/soda_jar.tres")


func test_shares_colours_with_the_sweep() -> void:
	assert_object(JAR.palette).is_same((load("res://data/vfx/flow/soda_sweep.tres") as FlowRibbonData).palette)
	var deep := JAR.palette.deep
	assert_float(deep.h * 360.0).is_greater(18.0)  # 핏빛·붉은 채움 아님
	var names: Array = FlowBurstFx.SHADER.get_shader_uniform_list().map(func(u: Dictionary) -> String: return String(u["name"]))
	assert_array(names).contains(["t", "lean", "noise_tex", "hot_col", "smoke_a"])


func test_shards_fly_bounce_and_settle_inside_the_circle() -> void:
	var s: FlowShards = auto_free(FlowShards.make(JAR, Vector2.RIGHT, 165.0))
	assert_int(s._bits.size()).is_between(6, 10)
	for b in s._bits:
		var land := 2.0 * float(b["up"]) / JAR.gravity
		assert_float(FlowShards.at(b, JAR, land * 0.5).z).is_greater(20.0)
		assert_float(FlowShards.at(b, JAR, land).z).is_equal_approx(0.0, 0.5)
		assert_float(FlowShards.at(b, JAR, land * 1.2).z).is_greater(1.0)  # 튕김
		var end := FlowShards.at(b, JAR, JAR.shard_life)
		assert_float(end.z).is_equal_approx(0.0, 0.01)
		assert_float(Vector2(end.x, end.y).length()).is_less_equal(165.0)


func test_burst_is_under_bodies_and_frees_itself() -> void:
	var parent := auto_free(Node2D.new()) as Node2D
	add_child(parent)
	var fx := FlowBurstFx.play(parent, JAR, Vector2(10, 20), Vector2.DOWN, 165.0)
	assert_bool(fx.z_as_relative).is_false()
	assert_float(JAR.life()).is_between(0.8, 1.3)
	fx._process(JAR.life() + 0.01)
	assert_bool(fx.is_queued_for_deletion()).is_true()


func test_who_uses_the_samples() -> void:
	var n := 0
	for f in DirAccess.get_files_at("res://data/vfx/element"):
		var s := load("res://data/vfx/element/" + f.trim_suffix(".remap")) as BossElementSet
		if s:
			n += s.bursts.size() + int(s.cone_flow != null)
	assert_int(n).is_equal(4)  # 구루시마 획(29), 소다 쓸기, 섞은 항아리, 연막 낙하 착지 흙먼지 (12-24) (갈다합 도끼는 지금 그림을 손질, test_art_trim)
	assert_object((load("res://data/vfx/element/galdahap_snow.tres") as BossElementSet).cone_flow).is_null()
	assert_object((load("res://data/vfx/element/soda_powder.tres") as BossElementSet).bursts["화약 항아리"]).is_same(load("res://data/vfx/flow/soda_jar_mix.tres"))


## 섞은 항아리 (12-23): 셰이더 불덩이 없이 이미 있는 폭발 그림의 속 하나를 0.24초, 판정 원 안에서.
func test_mix_jar_is_one_brief_core() -> void:
	var mix := load("res://data/vfx/flow/soda_jar_mix.tres") as FlowBurstData
	assert_bool(mix.fire).is_false()
	assert_float(mix.piece.time).is_less_equal(0.25)
	assert_float(mix.piece.size).is_less(2.0)  # 판정 지름보다 작게
	var parent := auto_free(Node2D.new()) as Node2D
	add_child(parent)
	var fx := FlowBurstFx.play(parent, mix, Vector2.ZERO, Vector2.DOWN, 165.0)
	assert_object(fx.material).is_null()
	assert_bool((fx.get_child(0) as FlowPieceFx).visible).is_true()  # 터지는 칸에 바로
	assert_object(fx.get_child(1)).is_instanceof(FlowShards)
	fx._process(0.1)
	assert_object(FxWarmup.flow_shader(mix)).is_null()
