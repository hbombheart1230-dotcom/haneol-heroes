extends GdUnitTestSuite
## 세종 유성 사임당식 (12-20, 범위 = 유성만): 그림만 — 떨어지는 별은 먹빛에서 스며 나오고, 터짐 그림은 유성 열쇠로 칠해진다.

const SJ := "res://data/heroes/sejong.tres"


func _hero() -> HeroData:
	return load(SJ) as HeroData


## 유성만 칠함 값이 있고, 영웅 열쇠 "sejong"은 없다 (정음진·성좌진·해시계·평타는 예전 그대로).
func test_only_meteor_has_paint() -> void:
	var paint := StrokeReveal.data().paint
	assert_bool(paint.has("sejong")).is_false()
	var p: Dictionary = paint.get(SejongBrush.KEY, {})
	assert_float(float(p.get("draw_on", 0.0))).is_equal_approx(0.24, 0.001)


## 유성 터짐 그림은 바깥으로 쓸려 그어지고, 사본이 유성 열쇠로 들여진다 (원본은 그대로).
func test_meteor_art_adopted_copy() -> void:
	var h := _hero()
	var v: SkillVfxData = h.kit.dash.vfx_impact
	assert_float(v.paint_sweep).is_greater(0.0)
	assert_bool(v.paint_out).is_true()
	var c := SejongBrush.meteor_art(v)
	assert_object(c).is_not_same(v)
	assert_str(StrokeReveal.hero_of(c)).is_equal(SejongBrush.KEY)
	assert_object(SejongBrush.meteor_art(v)).is_same(c)  # 한 번만 복사
	assert_float(StrokeReveal.draw_on_of(c)).is_equal_approx(0.24, 0.001)


## 유성만 흰 섬광 원판을 끈다 (none = 6), 다른 기술은 예전 그대로.
func test_hit_style_meteor_only() -> void:
	var k := _hero().kit
	assert_int(k.dash.hit_style).is_equal(6)
	assert_int(k.tap.hit_style).is_not_equal(6)
	assert_int(k.charge.hit_style).is_not_equal(6)
	assert_int(k.counter.hit_style).is_not_equal(6)


func test_fall_in_paints_star_from_ink() -> void:
	var fx := Node2D.new()
	add_child(fx)
	var rec := {"color": Color(1, 0.86, 0.45, 1), "size": 100.0, "dur": 1.0}
	SejongBrush.fall_in(fx, rec)
	assert_float((rec["color"] as Color).a).is_equal_approx(0.0, 0.001)  # 처음은 먹빛, 보이지 않게
	assert_float(float(rec["size"])).is_equal_approx(60.0, 0.01)
	await get_tree().create_timer(0.3).timeout
	assert_float((rec["color"] as Color).a).is_equal_approx(1.0, 0.001)  # 0.24초 뒤 제 색
	assert_float(float(rec["size"])).is_equal_approx(100.0, 0.01)
	fx.queue_free()
