extends GdUnitTestSuite
## 그림 없이 그리는 터짐 (12-23): 네모 = 판정 지름, 조각은 포물선으로 날아 한 번 튕기고 멈춘다, 판정 원 안. 쓸기와 같은 색 벌.

const JAR := preload("res://data/vfx/flow/soda_jar.tres")


func test_shares_colours_with_the_sweep() -> void:
	assert_object(JAR.palette).is_same(load("res://data/vfx/flow/soda_palette.tres"))  # 소다 공용 불. 쓸기만 삭는 색이 다른 제 벌 (12-25)
	var sweep := (load("res://data/vfx/flow/soda_sweep.tres") as FlowRibbonData).palette
	assert_float(absf(sweep.body.h - JAR.palette.body.h) * 360.0).is_less(6.0)  # 그래도 같은 불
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
	assert_int(n).is_equal(3)  # 구루시마 획(29), 소다 쓸기, 연막 낙하 착지 흙먼지 (12-24) (갈다합 도끼는 지금 그림을 손질, test_art_trim)
	assert_object((load("res://data/vfx/element/galdahap_snow.tres") as BossElementSet).cone_flow).is_null()
