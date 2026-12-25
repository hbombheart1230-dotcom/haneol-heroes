extends GdUnitTestSuite
## 한 번에 많이 맞을 때 충격 그림의 간단한 모양 (HitImpactData.crowd_full·crowd_streaks): 가장 최근 crowd_full개는 온전히,
## 더 오래된 것만 간단히. 적게 맞을 때는 아무것도 바뀌지 않는다 (2026-12-02 기술 많을 때 끊김: 맞은 적 28마리 = 호출 약 350).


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


## 12-24: 번개 맞음은 둥근 밝은 심 없이 줄기만 (정복자의 일격에서 적마다 흰 점). 다른 모양은 그대로, 줄기 뿌리 자리 (심 크기)도 그대로.
func test_thunder_hit_has_no_core_dot() -> void:
	var d := load("res://data/feel/hit_impact.tres") as HitImpactData
	assert_float(HitImpactData.style_k(d.style_core_alpha, HitImpactLayer.Style.THUNDER)).is_equal(0.0)
	assert_float(HitImpactData.style_k(d.style_core_alpha, HitImpactLayer.Style.WATER)).is_equal(0.0)  # 순신도 줄기만 (12-26)
	for s: int in [HitImpactLayer.Style.INK, HitImpactLayer.Style.GOLD, HitImpactLayer.Style.PETAL]:
		assert_float(HitImpactData.style_k(d.style_core_alpha, s)).is_equal(1.0)
	assert_float(HitImpactData.style_k(d.style_core_scale, HitImpactLayer.Style.THUNDER)).is_greater(0.0)
	assert_float(HitImpactData.style_k(HitImpactData.new().style_core_alpha, HitImpactLayer.Style.THUNDER)).is_equal(1.0)


## 맞은 자리 불꽃 (31): 영웅마다 제 색이고 흰 덩어리가 아니다 (순신 푸른 쪽, 세종 금빛, 사임당 보라).
func test_flame_wears_the_hero_colour() -> void:
	var d := load("res://data/feel/hit_impact.tres") as HitImpactData
	var c := d.flame_colors
	assert_int(c.size()).is_equal(HitImpactLayer.Style.size())
	for s: int in [HitImpactLayer.Style.WATER, HitImpactLayer.Style.GOLD, HitImpactLayer.Style.PETAL]:
		assert_float(c[s].s).is_greater(0.5)
	assert_bool(c[HitImpactLayer.Style.WATER].b > c[HitImpactLayer.Style.WATER].r * 2.0).is_true()
	assert_bool(c[HitImpactLayer.Style.GOLD].r > c[HitImpactLayer.Style.GOLD].b * 3.0).is_true()
	assert_bool(c[HitImpactLayer.Style.PETAL].b > c[HitImpactLayer.Style.PETAL].g * 2.0).is_true()


## 심 둘레 빛 번짐 원판도 없다 (31): 그림 테가 또렷해 맞은 적마다 유리 공으로 보였다 (사임당 발묵·화폭 촬영).
func test_no_glow_disc_around_the_flame() -> void:
	var d := load("res://data/feel/hit_impact.tres") as HitImpactData
	for s: int in [HitImpactLayer.Style.WATER, HitImpactLayer.Style.GOLD, HitImpactLayer.Style.PETAL]:
		assert_float(HitImpactData.style_k(d.style_glow_scale, s)).is_equal(0.0)


## 기술 명중은 짧고 굵은 붓 획 서넛 (31, 메인 12-25 "볏짚처럼"): 세종·사임당만, 바로 사라지고, 초록 기 없는 금 → 주황 끝.
func test_skill_hit_is_a_few_thick_strokes() -> void:
	var d := load("res://data/feel/hit_impact.tres") as HitImpactData
	assert_int(d.burst_strokes).is_between(3, 4)
	assert_float(d.burst_len / d.burst_thick).is_less(3.0)
	assert_float(d.burst_time).is_less_equal(0.14)
	assert_int(d.burst_edges.size()).is_equal(HitImpactLayer.Style.size())
	assert_float(d.burst_edges[HitImpactLayer.Style.THUNDER].a).is_equal(0.0)  # 광개토는 번개 그대로
	assert_float(d.burst_edges[HitImpactLayer.Style.WATER].a).is_equal(0.0)  # 순신은 29의 물결 줄기 (뾰족한 푸른 조각 금지, 12-26)
	for s: int in [HitImpactLayer.Style.GOLD, HitImpactLayer.Style.PETAL]:
		assert_float(d.burst_edges[s].a).is_equal(1.0)
		assert_float(d.burst_edges[s].v).is_less(d.flame_colors[s].v)
	for c: Color in [d.burst_edges[HitImpactLayer.Style.GOLD], d.flame_colors[HitImpactLayer.Style.GOLD]]:
		assert_float(c.h).is_between(0.03, 0.125)


## 순신은 어느 타든 (칼바람 잔 타격 1타, 기술 명중 3타, 붐빌 때도) 뾰족한 획·불꽃이 하나도 안 나오고 물결 줄기만. 세종은 획이 그대로 (12-26).
func test_yi_hits_draw_waves_only() -> void:
	var layer := auto_free(HitImpactLayer.new(load("res://data/feel/hit_impact.tres"))) as HitImpactLayer
	add_child(layer)
	for i in layer.data.crowd_full + 6:
		layer.add(Vector2(i * 40, 0), Vector2.RIGHT, 1 + i % 3, Color.WHITE, HitImpactLayer.Style.WATER)
	for i in layer.data.crowd_full + 6:
		layer._draw_one(i)
	assert_int(layer._streak.points.size()).is_equal(0)
	assert_int(layer._ring.points.size()).is_equal(0)  # 동그라미 없음
	assert_int(layer._wave.points.size()).is_greater(0)
	layer.add(Vector2.ZERO, Vector2.RIGHT, 3, Color.WHITE, HitImpactLayer.Style.GOLD)
	layer._t[layer.data.crowd_full + 6] = 0.03
	layer._draw_one(layer.data.crowd_full + 6)
	assert_int(layer._streak.points.size()).is_greater(0)
