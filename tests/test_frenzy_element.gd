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
		for t: Texture2D in [el.aura_tex, el.mote_tex, el.burst_tex, el.ring_tex]:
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


## 몸 기운 시안 (12-22): 시마즈·묵포공은 몸 둘레 고리 없이 조각(불길·벌)만 — 퍼지는 고리와 두 겹이 안 되게.
func test_body_motes_no_ring() -> void:
	for boss: String in BOSSES:
		var el := _el(boss)
		assert_object(el.mote_tex).override_failure_message(boss).is_not_null()
		assert_object(el.aura_tex).override_failure_message(boss).is_null()
		assert_object(el.ring_tex).override_failure_message(boss).is_not_null()


## 몸 기운 자리는 그려진 몸 기준: 불길은 머리 위까지 솟고, 같은 때엔 늘 같은 자리.
func test_motes_follow_drawn_body() -> void:
	var body := Vector2(40, 160)
	var el := _el("shimazu")
	var top := 0.0
	for i in el.mote_count:
		for k in 20:
			var m := BossFrenzyAura.mote_at(i, k * 0.1, body, el)
			top = minf(top, (m["pos"] as Vector2).y - float(m["len"]) * 0.5)  # 불길 끝
	assert_float(top).is_less(-body.y)
	assert_dict(BossFrenzyAura.mote_at(3, 1.0, body, el)).is_equal(BossFrenzyAura.mote_at(3, 1.0, body, el))  # 난수 없음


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


## 불길: 뿌리는 제자리(몸에 붙음), 끝은 시간에 따라 흔들린다.
func test_flame_root_is_fixed_and_tip_sways() -> void:
	var moved := 0.0
	for k in 20:
		assert_float(BossFrenzyAura.lick_bend(0.0, k * 0.07, 2)).is_equal_approx(0.0, 0.0001)
		moved = maxf(moved, absf(BossFrenzyAura.lick_bend(1.0, k * 0.07, 2)))
	assert_float(moved).is_between(0.08, 0.2)
