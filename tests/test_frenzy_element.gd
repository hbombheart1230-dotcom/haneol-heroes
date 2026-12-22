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


## 몸 둘레: 고리도 불꽃 그림도 없고 붓 기운만 (12-22 사용자).
func test_body_has_brush_wisps_only() -> void:
	for boss: String in BOSSES:
		var el := _el(boss)
		assert_object(el.aura_tex).override_failure_message(boss).is_null()
		assert_object(el.wisps).override_failure_message(boss).is_not_null()
		assert_bool(el.wisps.ink.get_luminance() < 0.1).is_true()  # 먹이 바탕
		assert_float(el.wisps.ember_width).is_less(0.5)  # 원소 빛은 안쪽 결에만
		assert_float(el.wisps.ember.g).is_greater(el.wisps.ember.r * 0.35)  # 빨강 아님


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


func _wisps(d: FrenzyWispData) -> FrenzyWisps:
	var w: FrenzyWisps = auto_free(FrenzyWisps.new())
	w.data = d
	return w


## 획은 몸 가장자리에서 나고, 위로 그어지고, 꼬리부터 마르고, 몸이 움직이면 뒤로 끌리고, 모일 때 가슴 쪽으로 간다.
func test_wisps_rise_dry_drag_and_gather() -> void:
	var d := _el("shimazu").wisps
	var body := Vector2(60, 180)
	for k in 20:
		var p := FrenzyWisps.spot(body, k / 20.0, float(k % 2), fmod(k * 0.37, 1.0), fmod(k * 0.61, 1.0), d.foot_share)
		assert_float(absf(p.x)).is_between(body.x * 0.45, body.x * 0.95)
		assert_float(p.y).is_between(-body.y * 0.8, 0.0)
	var w := _wisps(d)
	w._spawn(body, false)
	var from: Vector2 = w._list[0]["head"]
	for i in 12:
		w._clock += 0.02
		w.step(0.02, Vector2.ZERO, 0.0, body)
	var up: Vector2 = w._list[0]["head"]
	assert_float(up.y).is_less(from.y - 10.0)
	w.step(0.0, Vector2(40, 0), 0.0, body)
	assert_float((w._list[0]["head"] as Vector2).x).is_equal_approx(up.x - 40.0 * d.drag, 0.01)
	var far := (w._list[0]["head"] as Vector2).distance_to(Vector2(0, -90))
	w.step(0.0, Vector2.ZERO, 0.3, body)
	assert_float((w._list[0]["head"] as Vector2).distance_to(Vector2(0, -90))).is_less(far)
	w._clock += d.draw_time.y + d.dry_time + 0.1
	w.step(0.0, Vector2.ZERO, 0.0, body)
	w.step(0.0, Vector2.ZERO, 0.0, body)
	assert_int(w.alive()).is_equal(0)
	assert_float(FrenzyWisps.taper(0.0)).is_equal(0.0)
	assert_float(FrenzyWisps.taper(1.0)).is_less(0.1)
