extends GdUnitTestSuite
## 광개토 낙뢰 사임당식 (12-21): 그림은 20.18 그대로, 나타나고 사라지는 방식만 (GwBolt).

const GW := "res://data/heroes/gwanggaeto.tres"


func _bolt_skill() -> LightningSkill:
	return (load(GW) as HeroData).kit.charge as LightningSkill


## 낙뢰 전용 열쇠 하나만: "gwanggaeto" 영웅 열쇠는 없다 (1·2·3번·평타·내닫기는 20.18 그대로).
func test_only_bolt_key() -> void:
	var paint := StrokeReveal.data().paint
	assert_bool(paint.has("gwanggaeto")).is_false()
	assert_bool(GwBolt.on()).is_true()
	assert_float(GwBolt.line_on()).is_equal_approx(0.24, 0.001)
	assert_float(GwBolt.grow()).is_equal_approx(1.35, 0.001)


## 20.18 그림 값 그대로 (벼락 그림·줄기·크기).
func test_art_untouched() -> void:
	var v := _bolt_skill().vfx_impact
	assert_str(v.decal.resource_path).is_equal("res://assets/vfx/lightning.png")
	assert_int(v.bolt_segments).is_equal(7)
	assert_float(v.bolt_width).is_equal_approx(28.0, 0.01)
	assert_float(v.decal_size).is_equal_approx(280.0, 0.01)
	assert_float(v.decal_time).is_equal_approx(0.4, 0.001)
	assert_float(v.glow).is_equal_approx(0.7, 0.001)


## 땅 그림 사본: 열쇠로 들이고 줄기는 뺀다, 원본은 그대로, 한 번만 복사.
func test_ground_art_copy() -> void:
	var v := _bolt_skill().vfx_impact
	var c := GwBolt.ground_art(v)
	assert_object(c).is_not_same(v)
	assert_int(c.bolt_segments).is_equal(0)
	assert_int(v.bolt_segments).is_equal(7)
	assert_bool(c.paint_out).is_true()  # 바깥으로 그어짐 → 먹 그림자도 함께 칠해짐 (BossBrush.sweeps)
	assert_bool(BossBrush.sweeps(c)).is_true()
	assert_float(v.paint_sweep).is_equal(0.0)
	assert_str(StrokeReveal.hero_of(c)).is_equal(GwBolt.KEY)
	assert_str(StrokeReveal.hero_of(v)).is_not_equal(GwBolt.KEY)
	assert_object(GwBolt.ground_art(v)).is_same(c)
	assert_object(c.decal).is_same(v.decal)
	assert_float(StrokeReveal.draw_on_of(c)).is_equal_approx(0.42, 0.001)  # 번지는 시간이 눈에 보이게
	assert_float(c.decal_time).is_equal_approx(v.decal_time + 0.42, 0.001)
	assert_float(c.glow).is_equal_approx(0.25, 0.001)


## 앞서 긋기: 틈이 있으면 맞기 0.24초 전에 시작, 짧으면 MIN_DRAW.
func test_lead() -> void:
	var a := GwBolt.lead(0.5)
	assert_float(a.x).is_equal_approx(0.26, 0.001)
	assert_float(a.y).is_equal_approx(0.24, 0.001)
	var b := GwBolt.lead(0.1)
	assert_float(b.x).is_equal_approx(0.0, 0.001)
	assert_float(b.y).is_equal_approx(0.1, 0.001)
	var c := GwBolt.lead(0.0)
	assert_float(c.x).is_equal_approx(0.0, 0.001)
	assert_float(c.y).is_equal_approx(GwBolt.MIN_DRAW, 0.001)


## 줄기 붓끝: 위아래 끝은 가늘고 가운데는 제 굵기.
func test_tip_tapers_both_ends() -> void:
	assert_float(GwBoltLayer.tip(0.0)).is_less(0.2)
	assert_float(GwBoltLayer.tip(1.0)).is_less(0.35)
	assert_float(GwBoltLayer.tip(0.5)).is_equal_approx(1.0, 0.001)


## 마디를 둥글게: 끝점 그대로, 점이 늘어난다.
func test_smooth_keeps_ends() -> void:
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(30, 100), Vector2(0, 200)])
	var sm := GwBoltLayer.smooth(pts, 2)
	assert_int(sm.size()).is_greater(pts.size())
	assert_vector(sm[0]).is_equal(Vector2(0, 0))
	assert_vector(sm[sm.size() - 1]).is_equal(Vector2(0, 200))


## 줄기 기록: 처음엔 먹빛 짧게, draw초 뒤 땅까지 제 색 가장 진하게, 마르며 위부터 갉아지고 부푼다.
func test_line_paints_down_then_dries() -> void:
	var layer := GwBoltLayer.new()
	add_child(layer)
	layer.set_process(false)  # 시간은 시험이 돌린다
	var base := Color(1, 0.93, 0.3, 1)
	var rec := layer.add(PackedVector2Array([Vector2(0, -400), Vector2(10, -200), Vector2(0, 0)]), 28.0, base, 1.0,
		Color(0, 0, 0, 0.8), 1.35, 0.24, 0.22, 1.35)
	var lk := GwBoltLayer.look(rec)
	assert_float(float(lk[1])).is_less(0.05)  # 위에서 시작
	assert_float((lk[2] as Color).r).is_less(0.2)  # 먹빛
	layer.step(0.239)
	lk = GwBoltLayer.look(rec)
	assert_float(float(lk[1])).is_greater(0.99)  # 땅에 닿음
	assert_float((lk[2] as Color).r).is_greater(0.95)
	layer.step(0.15)
	lk = GwBoltLayer.look(rec)
	assert_float(float(lk[0])).is_greater(0.0)  # 꼬리(위)부터 마름
	var q := 0.15 / 0.22
	assert_float(float(lk[4])).is_greater(1.0 - q * Feedback.feel_data().bolt_thin + 0.05)  # 마르며 가늘어지는 것보다 부풂
	layer.step(0.2)
	assert_int(layer.count()).is_equal(0)
	layer.queue_free()


## 벼락마다 사본: 땅 그림·불똥 없이 (원본 그대로).
func test_mark_art_has_no_picture() -> void:
	var v := _bolt_skill().vfx_impact
	var m := GwBolt.mark_art(v)
	assert_object(m).is_not_same(v)
	assert_bool(m.has_decal()).is_false()
	assert_int(m.count).is_equal(0)
	assert_bool(v.has_decal()).is_true()
	assert_object(GwBolt.mark_art(v)).is_same(m)


## 번개 = 갈라지는 획 (점검표 12-21): 꺾일 때마다 굵기가 바뀌고 위가 굵고 아래로 가늘며, 잔가지 1~2.
func test_line_branches_and_width_varies() -> void:
	var layer := GwBoltLayer.new()
	add_child(layer)
	layer.set_process(false)
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(Vector2(20.0 * (i % 2), -420.0 + 60.0 * i))
	var rec := layer.add(pts, 28.0, Color(1, 0.93, 0.3, 1), 1.0, Color(0, 0, 0, 0.8), 1.35, 0.24, 0.22, 1.35)
	assert_int(layer.count()).is_between(2, 3)  # 줄기 + 잔가지 1~2
	var lo := 9.0
	var hi := 0.0
	for k in 21:
		var v := GwBoltLayer.profile(rec, k / 20.0)
		lo = minf(lo, v)
		hi = maxf(hi, v)
	assert_float(1.0 - lo / hi).is_greater_equal(0.5)  # 굵기 변동 ≥ 0.5
	assert_float(GwBoltLayer.profile({}, 1.0)).is_less(GwBoltLayer.profile({}, 0.0))  # 위가 굵고 아래로 가늘다
	layer.queue_free()


## 12-21 사용자 21 폰: 굵기 1.2배, 꺾임 더 각지게 (많고 크게). 먹 줄무늬는 굵기 비율 그대로.
func test_bolt_wider_and_sharper_1221() -> void:
	assert_float(GwBoltLayer.WIDTH_K).is_equal_approx(1.2, 0.001)
	assert_int(GwBoltLayer.BENDS.x).is_greater_equal(4)
	assert_float(GwBoltLayer.BEND_AMP).is_greater(1.7)
	assert_bool(GwBoltLayer.INK_GRAIN).is_true()


## 12-21: 낙뢰 색 = 광개토 다른 번개와 같은 데이터 색 (낙뢰만 더 짙은 금 섞기 없음).
func test_bolt_colour_matches_other_bolts() -> void:
	assert_float(GwBolt.GOLD_MIX).is_equal(0.0)
