extends GdUnitTestSuite
## 광폭 둘레 원소 그림 (12-22, FrenzyElementData): 원소 대장만 바뀐다 (고리는 test_frenzy_ring).

const BOSSES := {"shimazu": "shimazu_fire"}


func _el(boss: String) -> FrenzyElementData:
	return (load("res://data/vfx/element/%s.tres" % BOSSES[boss]) as BossElementSet).frenzy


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
		for t: Texture2D in [el.aura_tex, el.burst_tex]:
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


## 몸 둘레: 고리도 불꽃 그림도 없다 (12-22 사용자).
func test_no_art_around_the_body() -> void:
	for boss: String in BOSSES:
		assert_object(_el(boss).aura_tex).override_failure_message(boss).is_null()


## 시마즈 광폭 몸빛은 꺼 둔다 (12-23 메인: 붉은 갑옷이 갈색으로 뭉개짐) — 갑옷 제 색 그대로.
func test_shimazu_keeps_armour_colours() -> void:
	assert_float(_el("shimazu").body_glow.a).is_equal(0.0)
