extends GdUnitTestSuite
## 변형 고르기 (32, 메인 12-25): 두 줄이 차면 저절로 붙는 대신 쓸어버리기·몰아치기 두 장. 순신만 켜짐, 다른 영웅은 예전 완성 그대로.

const SLOTS := [&"tap", &"dash", &"charge", &"counter"]


func _hero(id: String) -> HeroData:
	return load("res://data/heroes/%s.tres" % id) as HeroData


func test_yi_has_a_sweep_and_a_focus_for_each_skill() -> void:
	var h := _hero("yi_sun_sin")
	for slot: StringName in SLOTS:
		var two := FormSides.cards(h, slot)
		assert_int(two.size()).override_failure_message(String(slot)).is_equal(2)
		assert_str(String(two[0].side)).is_equal("sweep")
		assert_str(String(two[1].side)).is_equal("focus")
		for u in two:
			assert_float(u.weight).is_equal(0.0)  # 평소 손·정예 고르기에 나오지 않는다
			assert_bool(u.auto).is_false()
			assert_int(u.line.replace(" ", "").length()).override_failure_message("%s 한 줄 '%s'" % [u.id, u.line]).is_less_equal(12)


func test_other_heroes_keep_the_auto_finish() -> void:
	for id: String in ["gwanggaeto", "sejong", "shin_saimdang"]:
		var h := _hero(id)
		for slot: StringName in SLOTS:
			assert_bool(FormSides.sided(h, slot)).override_failure_message("%s %s" % [id, slot]).is_false()
			assert_int(h.major_pool.upgrades.filter(func(m: UpgradeDef) -> bool: return m.auto and m.form_of == slot).size()).is_equal(1)


func test_chosen_form_closes_the_other_side() -> void:
	var h := _hero("yi_sun_sin")
	var two := FormSides.cards(h, &"tap")
	assert_bool(FormSides.chosen(h, &"tap", {})).is_false()
	assert_bool(FormSides.chosen(h, &"tap", {two[1].id: 1})).is_true()
	assert_bool(FormPick.closed(h.major_pool, two[0], {two[1].id: 1})).is_true()
