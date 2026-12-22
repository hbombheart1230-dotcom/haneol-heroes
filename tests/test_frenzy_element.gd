extends GdUnitTestSuite
## 광폭 둘레 원소 그림 (12-22, FrenzyElementData): 원소 대장만 바뀌고, 고리 판정·박자·피해는 그대로, 고리 그림 띠가 다치는 띠에 맞는다.

const BOSSES := {"shimazu": "shimazu_fire"}


func _el(boss: String) -> FrenzyElementData:
	return (load("res://data/vfx/element/%s.tres" % BOSSES[boss]) as BossElementSet).frenzy


## 고리 판정은 데이터째 그대로 (그림만 바뀜).
func test_ring_judgement_unchanged() -> void:
	var d := load(FrenzyRing.DATA_PATH) as FrenzyRingData
	assert_float(d.every).is_equal(0.6)
	assert_float(d.life).is_equal(0.9)
	assert_float(d.scale).is_equal(2.6)
	assert_float(d.band_in).is_equal(0.78)
	assert_float(d.band_out).is_equal(1.0)
	assert_float(d.hit_until).is_equal(0.6)
	assert_int(d.hero_damage).is_equal(5)
	var p := {"c": Vector2.ZERO, "r": 200.0, "t": 0.3, "hit": false}
	assert_bool(FrenzyRing.touches(p, Vector2(190, 0), 10.0, d)).is_true()
	assert_bool(FrenzyRing.touches(p, Vector2(100, 0), 10.0, d)).is_false()


## 고리 그림의 띠(알파 무게 10%~90% 반지름)가 다치는 띠 둘레에: 바깥은 고리 반지름 ±6%, 안쪽은 band_in보다 0.12 안 넘게 안으로.
func test_ring_art_matches_band() -> void:
	var d := load(FrenzyRing.DATA_PATH) as FrenzyRingData
	for boss: String in BOSSES:
		var el := _el(boss)
		assert_object(el).override_failure_message(boss).is_not_null()
		var q := _radial(el.ring_tex)
		assert_float(q.y * el.ring_fit).override_failure_message("%s 바깥 %.3f" % [boss, q.y * el.ring_fit]).is_between(0.94, 1.06)
		assert_float(q.x * el.ring_fit).override_failure_message("%s 안쪽 %.3f" % [boss, q.x * el.ring_fit]).is_greater(d.band_in - 0.12)


## 원소 벌이 없는 우두머리면 예전 그림 (null).
func test_only_element_bosses() -> void:
	var e := Enemy.new()
	e.data = load("res://data/enemies/noryang_shimazu.tres") as EnemyData
	assert_object(BossFrenzyAura.element_of(e)).is_same(_el("shimazu"))
	e.data = EnemyData.new()
	assert_object(BossFrenzyAura.element_of(e)).is_null()
	e.free()


## 그림 색: 보라·빨강 없음 (빨강은 예고에만, 시마즈 불은 주황·먹).
func test_palette() -> void:
	for boss: String in BOSSES:
		var el := _el(boss)
		for t: Texture2D in [el.aura_tex, el.burst_tex, el.ring_tex]:
			if t == null:
				continue
			var img := t.get_image()
			img.decompress()
			var bad := 0
			var n := 0
			for y in range(0, img.get_height(), 6):
				for x in range(0, img.get_width(), 6):
					var c := img.get_pixel(x, y)
					if c.a < 0.3:
						continue
					n += 1
					var purple := c.b > c.g + 0.12 and c.r > c.g + 0.08
					var red := c.r > 0.55 and c.g < c.r * 0.35 and c.b < c.r * 0.35
					bad += int(purple or red)
			assert_float(float(bad) / maxf(n, 1.0)).override_failure_message("%s %s" % [boss, t.resource_path]).is_less(0.02)


## 몸 둘레: 고리도 불꽃 그림도 없고 윤곽에서 자라는 붓결만 (12-22 사용자).
func test_body_has_contour_only() -> void:
	for boss: String in BOSSES:
		var el := _el(boss)
		assert_object(el.aura_tex).override_failure_message(boss).is_null()
		assert_object(el.contour).override_failure_message(boss).is_not_null()
		assert_bool(el.contour.ink.get_luminance() < 0.1).is_true()  # 먹이 바탕
		assert_float(el.contour.low_share).is_less(0.3)  # 아래쪽은 거의 없게
		assert_float(el.contour.ember.g).is_greater(el.contour.ember.r * 0.35)  # 빨강 아님


## 알파 무게 10%·90% 반지름 (그림 반지름 몫, 성기게 6px마다).
func _radial(t: Texture2D) -> Vector2:
	var img := t.get_image()
	img.decompress()
	var w := img.get_width()
	var h := img.get_height()
	var bins := PackedFloat32Array()
	bins.resize(50)
	var total := 0.0
	for y in range(0, h, 6):
		for x in range(0, w, 6):
			var a := img.get_pixel(x, y).a
			if a <= 0.0:
				continue
			var r := Vector2(x - w * 0.5, y - h * 0.5).length() / (w * 0.5)
			bins[mini(int(r * 50.0), 49)] += a
			total += a
	var acc := 0.0
	var lo := -1.0
	for i in 50:
		acc += bins[i]
		if lo < 0.0 and acc >= total * 0.1:
			lo = (i + 1) / 50.0
		if acc >= total * 0.9:
			return Vector2(lo, (i + 1) / 50.0)
	return Vector2(lo, 1.0)


## 광폭 불빛: 약하게만 (원래 갑옷·얼굴 색이 남게), 빨강 아님. 밝은 붓 테는 없다 (12-22 사용자 '흰색 오라 빼자').
func test_body_glow_is_partial_and_not_red() -> void:
	var el := _el("shimazu")
	assert_float(el.body_glow.a).is_between(0.2, 0.85)
	assert_float(el.body_glow.g).is_greater(el.body_glow.r * 0.4)
	assert_float(el.body_glow_from).is_greater(0.3)


## 기운은 몸 윤곽에서 자란다: 보통 길이로 자라고, 움직이면 뒤로 끌리고(위 끝 있음), 치기 전 짧아지고, 치는 순간 길어졌다 돌아온다.
func test_contour_drags_gathers_and_releases() -> void:
	var d := _el("shimazu").contour
	var c: FrenzyContour = auto_free(FrenzyContour.new())
	c.data = d
	for i in 60:
		c.step(1.0 / 60.0, Vector2(600, 0), false, false)
	assert_float(c.length_now()).is_equal_approx(1.0, 0.02)
	assert_float(c._lag.x).is_between(-d.drag_max - 0.01, -d.drag_max * 0.9)
	for i in 16:
		c.step(1.0 / 60.0, Vector2.ZERO, true, false)
	assert_float(c.length_now()).is_less(0.35)
	c.step(1.0 / 60.0, Vector2.ZERO, false, true)
	assert_float(c.length_now()).is_greater(d.release * 0.9)
	for i in 60:
		c.step(1.0 / 60.0, Vector2.ZERO, false, false)
	assert_float(c.length_now()).is_equal_approx(1.0, 0.02)
	assert_float(c._lag.length()).is_less(1.0)


## 3D 몸이 없거나 시뮬 시계면 붙지 않는다.
func test_contour_needs_a_live_body() -> void:
	assert_object(FrenzyContour.attach(null, _el("shimazu").contour)).is_null()
