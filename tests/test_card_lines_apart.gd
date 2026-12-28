extends GdUnitTestSuite
## 한 영웅의 패는 한 줄이 서로 다르다 (36, 사용자 12-28 "한마리 더나 나비하나더나 그게 그거자나"): 보통 패·완성·변형·짝패 모두, 우리말과 영어로.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func after_test() -> void:
	Loc.apply(Loc.KO)


## 한 줄 → 그 줄을 쓰는 패들. 화면에 안 나오는 옛 패(한 줄 없음)는 뺀다.
func _by_line(hero: String) -> Dictionary:
	var h := load("res://data/heroes/%s.tres" % hero) as HeroData
	var seen: Dictionary = {}
	for u: UpgradeDef in h.upgrade_pool.upgrades + h.major_pool.upgrades:
		if u.line != "":
			seen.get_or_add(Loc.t(u.line), []).append(String(u.id))
	return seen


func test_no_two_cards_of_a_hero_share_a_line() -> void:
	for lang: String in [Loc.KO, Loc.EN]:
		Loc.apply(lang)
		for hero: String in HEROES:
			var seen := _by_line(hero)
			assert_int(seen.size()).override_failure_message("%s: 한 줄이 있는 패가 너무 적다" % hero).is_greater(15)
			for line: String in seen:
				assert_int((seen[line] as Array).size()).override_failure_message("%s (%s): '%s' 한 줄을 같이 쓴다 %s" % [hero, lang, line, seen[line]]).is_equal(1)


## 보통 패는 고르는 화면에 기술 이름과 큰 말만 나온다 (UpgradeCardLayout.rows): 한 기술의 두 패가 같은 큰 말을 쓰면 똑같은 패로 보인다.
func test_no_two_plain_cards_of_a_skill_share_a_word() -> void:
	for lang: String in [Loc.KO, Loc.EN]:
		Loc.apply(lang)
		for hero: String in HEROES:
			var h := load("res://data/heroes/%s.tres" % hero) as HeroData
			var seen: Dictionary = {}
			for u: UpgradeDef in h.upgrade_pool.upgrades:
				if u.word == "" or u.weight <= 0.0 or u.mods.is_empty() or FormPairArt.special(u):
					continue
				var key := "%s|%s|%s" % [u.mods[0].target, u.who, Loc.t(u.word, Loc.CARD)]
				assert_bool(seen.has(key)).override_failure_message("%s (%s): %s와 %s가 똑같이 보인다 (%s)" % [hero, lang, u.id, seen.get(key, ""), key]).is_false()
				seen[key] = u.id
			assert_int(seen.size()).override_failure_message("%s: 큰 말이 있는 패가 너무 적다" % hero).is_greater(7)
