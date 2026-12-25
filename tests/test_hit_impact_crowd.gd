extends GdUnitTestSuite
## 한 번에 많이 맞을 때 충격 그림의 간단한 모양 (HitImpactData.crowd_full·crowd_streaks): 가장 최근 crowd_full개는 온전히,
## 더 오래된 것만 간단히. 적게 맞을 때는 아무것도 바뀌지 않는다 (2026-12-02 기술 많을 때 끊김: 맞은 적 28마리 = 호출 약 350).

const HEROES := [HitImpactLayer.Style.WATER, HitImpactLayer.Style.THUNDER, HitImpactLayer.Style.GOLD, HitImpactLayer.Style.PETAL]


func _layer() -> HitImpactLayer:
	var layer := auto_free(HitImpactLayer.new(HitImpactData.new())) as HitImpactLayer
	add_child(layer)
	return layer


func test_few_hits_are_never_lite() -> void:
	var layer := _layer()
	var full := layer.data.crowd_full
	for i in full:
		layer.add(Vector2(i * 10, 0), Vector2.RIGHT, 1, Color.WHITE)
	for i in full:
		assert_bool(layer._is_crowded(i)).is_false()


func test_many_hits_only_older_are_lite() -> void:
	var layer := _layer()
	var full := layer.data.crowd_full
	var total := full + 10
	for i in total:
		layer.add(Vector2(i * 10, 0), Vector2.RIGHT, 1, Color.WHITE)
	var lite := 0
	for i in total:
		if layer._is_crowded(i):
			lite += 1
	assert_int(lite).is_equal(total - full)
	assert_bool(layer._is_crowded(total - 1)).is_false()  # 가장 최근
	assert_bool(layer._is_crowded(0)).is_true()  # 가장 오래된


func test_spark_is_never_lite() -> void:
	var layer := _layer()
	for i in layer.data.crowd_full + 6:
		layer.add(Vector2(i, 0), Vector2.RIGHT, 1, Color.WHITE)
	layer.add_spark(Vector2.ZERO)
	for i in layer.data.max_active:
		if layer._step[i] == HitImpactLayer.SPARK:
			assert_bool(layer._is_crowded(i)).is_false()


## 네 영웅 맞은 자리는 둥근 심·고리·불꽃 없이 줄기만 (번개 12-24, 나머지 12-26). 줄기 뿌리 자리 (심 크기)는 그대로.
func test_hero_hits_have_no_core() -> void:
	var d := load("res://data/feel/hit_impact.tres") as HitImpactData
	for s: int in HEROES:
		assert_float(HitImpactData.style_k(d.style_core_alpha, s)).is_equal(0.0)
		assert_float(HitImpactData.style_k(d.style_core_scale, s)).is_greater(0.0)
	assert_float(HitImpactData.style_k(d.style_core_alpha, HitImpactLayer.Style.INK)).is_equal(1.0)
	assert_float(HitImpactData.style_k(HitImpactData.new().style_core_alpha, HitImpactLayer.Style.THUNDER)).is_equal(1.0)


## 심 둘레 빛 번짐 원판도 없다 (31): 그림 테가 또렷해 맞은 적마다 유리 공으로 보였다 (사임당 발묵·화폭 촬영).
func test_no_glow_disc_around_the_flame() -> void:
	var d := load("res://data/feel/hit_impact.tres") as HitImpactData
	for s: int in [HitImpactLayer.Style.WATER, HitImpactLayer.Style.GOLD, HitImpactLayer.Style.PETAL]:
		assert_float(HitImpactData.style_k(d.style_glow_scale, s)).is_equal(0.0)


## 어느 타든 (칼바람 잔 타격 1타, 기술 명중 3타, 붐빌 때도) 순신은 물결 줄기만, 넷 다 동그라미가 없다 (12-26).
func test_hero_hits_draw_strokes_only() -> void:
	for style: int in HEROES:
		var layer := auto_free(HitImpactLayer.new(load("res://data/feel/hit_impact.tres"))) as HitImpactLayer
		add_child(layer)
		var n := layer.data.crowd_full + 6
		for i in n:
			layer.add(Vector2(i * 40, 0), Vector2.RIGHT, 1 + i % 3, Color.WHITE, style)
		for i in n:
			layer._draw_one(i)
		assert_int(layer._ring.points.size()).is_equal(0)
		assert_int(layer._streak.points.size() + layer._wave.points.size() + layer._bolt.points.size()).is_greater(0)
		if style == HitImpactLayer.Style.WATER:
			assert_int(layer._streak.points.size()).is_equal(0)  # 뾰족한 조각 없음
