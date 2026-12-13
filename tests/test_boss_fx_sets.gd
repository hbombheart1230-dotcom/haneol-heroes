extends GdUnitTestSuite
## 대장 고유 효과 세트 (구루시마 본, 12-13~): 대장마다 제 붓 그림 아틀라스, 기본 '강하게'(hit_boost 1.3), 빨강·금색 없음. 겉모습만.
## 새 대장을 더하면 BOSSES에 한 줄.

## 적 id → 세트 이름 (data/vfx/enemy/<이름>_fx.tres, assets/vfx/enemy/<이름>_fx.png)
const BOSSES := {
	"myeongnyang_kurushima": "kurushima",
	"noryang_shimazu": "shimazu",
	"tsushima_pirate_chief": "tsushima",
	"yodong_murongxi": "murongxi",
	"boss_general": "galohan",
	"four_garrisons_chief": "limanju",
	"jurchen_chieftain": "galdahap",
	"silla_relief_chief": "oshiwake",
	"cc_frog": "oidang",
	"chochungdo2_mantis": "jukrim",
}
const KIND := EnemyAttackData.Kind
const SLOT := EnemyFxSet.Slot


func _fx_set(name: String) -> EnemyFxSet:
	return load("res://data/vfx/enemy/%s_fx.tres" % name) as EnemyFxSet


func test_each_boss_uses_own_set_strong_by_default() -> void:
	for id: String in BOSSES:
		var boss := load("res://data/enemies/%s.tres" % id) as EnemyData
		var fx := _fx_set(BOSSES[id])
		assert_object(boss.attack_fx).override_failure_message(id).is_same(fx)
		assert_float(fx.hit_boost).override_failure_message(id).is_equal_approx(1.3, 0.001)


func test_each_set_draws_from_own_atlas_without_red_or_gold() -> void:
	for id: String in BOSSES:
		var name: String = BOSSES[id]
		var fx := _fx_set(name)
		var atlas := load("res://assets/vfx/enemy/%s_fx.png" % name)
		for k in KIND.values():
			var any := fx.get_slot(SLOT.STRIKE, k) != null or fx.get_slot(SLOT.IMPACT, k) != null
			assert_bool(any).override_failure_message("%s 꼴 %d 비었음" % [name, k]).is_true()
		for arr in [fx.windup, fx.strike, fx.impact]:
			for v: SkillVfxData in arr:
				if v == null:
					continue
				assert_bool(v.gold_ring).is_false()
				var tex := (v.strip if v.strip else v.decal) as AtlasTexture
				if tex:
					assert_object(tex.atlas).override_failure_message(name).is_same(atlas)
				for c: Color in [v.color, v.glow_color, v.ground_color, v.gather_color]:
					var redish := c.a > 0.05 and c.r > 0.6 and c.g < 0.35 and c.b < 0.35
					var goldish := c.a > 0.05 and c.r > 0.75 and c.g > 0.55 and c.b < 0.3
					assert_bool(redish or goldish).override_failure_message("%s 빨강·금색 %s" % [name, c]).is_false()


## 아틀라스 그림에 빨간 화소가 거의 없다 (붉은 기는 적 예고 몫).
func test_atlases_have_no_red_pixels() -> void:
	for id: String in BOSSES:
		var img := (load("res://assets/vfx/enemy/%s_fx.png" % BOSSES[id]) as Texture2D).get_image()
		img.decompress()
		var red := 0
		var seen := 0
		for y in range(0, img.get_height(), 4):
			for x in range(0, img.get_width(), 4):
				var c := img.get_pixel(x, y)
				if c.a < 0.15:
					continue
				seen += 1
				if c.r > c.g + 0.12 and c.r > c.b + 0.12 and c.r > c.b * 1.3:
					red += 1
		assert_float(float(red) / maxf(seen, 1)).override_failure_message(BOSSES[id]).is_less(0.01)


## 맞닿음 터짐을 몸 아래 바닥 층에 (영웅을 덮지 않게): 대마도 두목·갈로한·갈다합·오이당·죽림공. 명량 구루시마는 갑판이 바닥 층을 덮으니 위 층 그대로.
func test_impact_under_bodies_only_where_floor_shows() -> void:
	for n in ["tsushima", "galohan", "galdahap", "oidang", "jukrim"]:
		assert_bool(_fx_set(n).impact_under_bodies).override_failure_message(n).is_true()
	assert_bool(_fx_set("kurushima").impact_under_bodies).is_false()
