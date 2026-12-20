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
	assert_float(GwBolt.draw_on()).is_equal_approx(0.24, 0.001)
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
	assert_float(StrokeReveal.draw_on_of(c)).is_equal_approx(0.24, 0.001)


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


## 꺾은선 자르기: 위(첫 점)부터 몫만큼.
func test_cut() -> void:
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(0, 100), Vector2(0, 200)])
	var half := GwBolt.cut(pts, 0.0, 0.5)
	assert_int(half.size()).is_equal(2)
	assert_vector(half[1]).is_equal_approx(Vector2(0, 100), Vector2.ONE * 0.01)
	var tail := GwBolt.cut(pts, 0.25, 1.0)
	assert_vector(tail[0]).is_equal_approx(Vector2(0, 50), Vector2.ONE * 0.01)
	assert_vector(tail[tail.size() - 1]).is_equal_approx(Vector2(0, 200), Vector2.ONE * 0.01)
	assert_int(GwBolt.cut(pts, 0.0, 1.0).size()).is_equal(3)


## 줄기 기록: 처음엔 먹빛 짧게, draw초 뒤 땅까지 제 색 가장 진하게, 마르며 위부터 갉아지고 부푼다.
func test_descend_paints_down_then_dries() -> void:
	var fx := Node2D.new()
	add_child(fx)
	var pts := PackedVector2Array([Vector2(0, -400), Vector2(10, -200), Vector2(0, 0)])
	var base := Color(1, 0.93, 0.3, 1)
	var rec := {"kind": "bolt", "pts": pts, "w": 28.0, "t": 0.0, "dur": 0.22, "color": base, "a": 1.0,
		"sh": Color(0, 0, 0, 0.8), "shw": 1.35}
	var tw := GwBolt.descend(fx, rec, 0.24)
	tw.pause()  # 시간은 시험이 돌린다 (부하에 흔들리지 않게)
	assert_float((rec["pts"] as PackedVector2Array)[-1].y).is_less(-390.0)  # 위에서 시작
	assert_float((rec["color"] as Color).r).is_less(0.2)  # 먹빛
	tw.custom_step(0.245)
	var p: PackedVector2Array = rec["pts"]
	assert_vector(p[p.size() - 1]).is_equal_approx(Vector2(0, 0), Vector2.ONE * 1.0)  # 땅에 닿음
	assert_float((rec["color"] as Color).r).is_equal_approx(1.0, 0.01)
	tw.custom_step(0.17)
	assert_float((rec["pts"] as PackedVector2Array)[0].y).is_greater(-400.0)  # 꼬리(위)부터 마름
	assert_float(float(rec["w"])).is_greater(28.0)  # 부풂
	fx.queue_free()
