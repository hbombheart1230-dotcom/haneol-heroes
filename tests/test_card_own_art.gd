extends GdUnitTestSuite
## 기술 패는 저마다 제 그림을 쓴다 (34, 사용자 12-28 "스킬패도 예전이 더 나은 것 같은데"): 넓게와 많이가 같은 그림이 되지 않게.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func test_every_skill_card_shows_its_own_picture() -> void:
	for id: String in HEROES:
		var b := RunBuild.new()
		b.hero = load("res://data/heroes/%s.tres" % id) as HeroData
		var c: UpgradeCards = auto_free(UpgradeCards.new())
		c.build = b
		var seen := {}
		var rows := 0
		for u: UpgradeDef in b.hero.upgrade_pool.upgrades:
			if u.row == &"":
				continue
			rows += 1
			var pic := c.icon_of(u)
			assert_object(pic).override_failure_message("%s/%s" % [id, u.id]).is_same(u.icon)
			assert_str(pic.resource_path.get_file().get_basename()).is_equal(String(u.id))
			assert_bool(seen.has(pic)).override_failure_message("%s/%s 그림이 겹친다" % [id, u.id]).is_false()
			seen[pic] = true
		assert_int(rows).is_equal(8)
