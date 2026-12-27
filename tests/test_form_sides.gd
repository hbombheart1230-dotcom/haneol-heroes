extends GdUnitTestSuite
## 변형 고르기 (32, 메인 12-25): 두 줄이 차면 저절로 붙는 것 없이 쓸어버리기·몰아치기 두 장 (사용자 12-27). 판에서 뜨는 흐름은 test_form_pick_hand.

const SLOTS := [&"tap", &"dash", &"charge", &"counter"]
const READY := [["sejong", &"tap"], ["sejong", &"dash"], ["sejong", &"charge"], ["sejong", &"counter"],
	["shin_saimdang", &"tap"], ["shin_saimdang", &"dash"], ["shin_saimdang", &"charge"], ["shin_saimdang", &"counter"]]  ## 순신 말고 변형 둘이 갖춰진 칸 (저절로 붙는 완성은 그대로 하나)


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
			assert_int(u.line.replace(" ", "").length()).override_failure_message("%s 한 줄 '%s'" % [u.id, u.line]).is_less_equal(12)


func test_other_heroes_have_one_base_finish() -> void:
	for id: String in ["sejong", "shin_saimdang"]:
		var h := _hero(id)
		for slot: StringName in SLOTS:
			assert_bool(FormSides.sided(h, slot)).override_failure_message("%s %s" % [id, slot]).is_equal(READY.has([id, slot]))
			assert_int(h.major_pool.upgrades.filter(func(m: UpgradeDef) -> bool: return m.auto and m.form_of == slot).size()).is_equal(1)


func test_chosen_form_closes_the_other_side() -> void:
	var h := _hero("yi_sun_sin")
	var two := FormSides.cards(h, &"tap")
	assert_bool(FormSides.chosen(h, &"tap", {})).is_false()
	assert_bool(FormSides.chosen(h, &"tap", {two[1].id: 1})).is_true()
	assert_bool(FormPick.closed(h.major_pool, two[0], {two[1].id: 1})).is_true()


func _build() -> RunBuild:
	var b := RunBuild.new()
	b.own = false
	b.hero = (load("res://data/heroes/yi_sun_sin.tres") as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	return b


func _finish(b: RunBuild, slot: StringName) -> void:
	for row: StringName in [&"wide", &"many"]:
		var c: UpgradeDef = b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == slot)[0]
		for i in SkillRows.full():
			b.apply(c)


## 순신에서 예전에 저절로 붙던 쪽 (자료의 auto 표시).
func _auto_side(h: HeroData, slot: StringName) -> UpgradeDef:
	var got := FormSides.cards(h, slot).filter(func(u: UpgradeDef) -> bool: return u.auto)
	return got[0] if not got.is_empty() else null


## 네 영웅 모든 칸: 다 채워도 붙는 것은 고른 두 패뿐이다.
func test_completion_attaches_nothing_and_waits_for_a_choice() -> void:
	for id: String in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		for slot: StringName in SLOTS:
			var b := _build_of(id)
			_finish(b, slot)
			assert_int(b.picked.size()).override_failure_message("%s %s %s" % [id, slot, b.picked]).is_equal(2)
			assert_int(b.order.size()).is_equal(SkillRows.full() * 2)
			assert_bool(b.pending_forms.has(slot)).is_true()
			assert_str(String(FormSides.owed(b))).is_equal(String(slot))


func test_hand_is_sweep_focus_and_a_normal_card_then_repeats_twice() -> void:
	var b := _build()
	_finish(b, &"tap")
	var normal: UpgradeDef = b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == &"wide" and u.weight > 0.0)[0]
	for shown in FormSides.SHOWN:
		var hand: Array[UpgradeDef] = [normal, normal, normal]
		assert_str(String(FormSides.mix(b, hand))).is_equal("tap")
		assert_int(hand.size()).is_equal(3)
		assert_str(String(hand[0].side)).is_equal("sweep")
		assert_str(String(hand[1].side)).is_equal("focus")
		assert_object(hand[2]).is_same(normal)
	var again: Array[UpgradeDef] = [normal]
	assert_str(String(FormSides.mix(b, again))).is_equal("")  # 세 번 뒤엔 그만


## 사임당: 풀벌레와 발묵의 두 줄이 차면 다음 손에 제 변형 둘이 뜬다. 고르면 그 칸은 닫힌다.
func test_saimdang_critters_and_ink_offer_their_forms() -> void:
	for row: Array in [[&"tap", &"critter_flutter", &"major_focus", &"major_butterflies"], [&"dash", &"ink_spatter", &"major_cloud", &"ink_splash"]]:
		for pick in 2:
			var b := _build_of("shin_saimdang")
			_finish(b, row[0])
			assert_int(int(b.picked.get(row[3], 0))).override_failure_message(String(row[3])).is_equal(0)
			var normal: UpgradeDef = b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == &"wide" and u.weight > 0.0)[0]
			var hand: Array[UpgradeDef] = [normal, normal, normal]
			assert_str(String(FormSides.mix(b, hand))).is_equal(String(row[0]))
			assert_str(String(hand[0].id)).is_equal(String(row[1]))
			assert_str(String(hand[1].id)).is_equal(String(row[2]))
			b.apply(hand[pick])
			assert_int(int(b.picked.get(row[3], 0))).override_failure_message(String(row[3])).is_equal(1)  # 완성은 변형과 함께
			var again: Array[UpgradeDef] = [normal]
			assert_str(String(FormSides.mix(b, again))).is_equal("")
			var sk: SkillDef = b.hero.kit.tap if row[0] == &"tap" else b.hero.kit.dash
			assert_bool(CritterForms.on(sk) if sk is CritterSkill else InkForms.on(sk)).override_failure_message(String(row[1 + pick])).is_true()


func test_choosing_a_form_attaches_only_it_and_closes_the_offer() -> void:
	var b := _build()
	_finish(b, &"tap")
	var two := FormSides.cards(b.hero, &"tap")
	var auto := _auto_side(b.hero, &"tap")
	var other: UpgradeDef = two[1] if two[0] == auto else two[0]
	b.apply(other)
	assert_int(int(b.picked.get(auto.id, 0))).is_equal(0)
	assert_int(int(b.picked.get(other.id, 0))).is_equal(1)
	assert_bool(b.pending_forms.has(&"tap")).is_false()
	var hand: Array[UpgradeDef] = [auto]
	assert_str(String(FormSides.mix(b, hand))).is_equal("")


## 어느 변형을 골라도 예전 결과와 같다: 바탕 완성(있으면) + 변형 + 고른 몫이 한 번씩, 이 차례로 (저절로 붙던 값 + 고른 몫).
func test_each_form_gives_the_old_total_once() -> void:
	for id: String in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		for slot: StringName in SLOTS:
			for k in 2:
				var b := _build_of(id)
				_finish(b, slot)
				var u: UpgradeDef = FormSides.cards(b.hero, slot)[k]
				var base := FormSides.base_of(b.hero, slot)
				var mods: Array = (base.mods if base else []) + u.mods + u.chosen_mods
				var want := {}
				for m: StatMod in mods:
					var key := [m.target, m.property]
					want[key] = m.apply_to(want.get(key, b.target_of(m.target).get(m.property)))
				b.apply(u)
				for key: Array in want:
					assert_float(float(b.target_of(key[0]).get(key[1]))).override_failure_message("%s %s %s" % [id, u.id, key]).is_equal_approx(float(want[key]), 0.0001)
				assert_int(int(b.picked[u.id])).is_equal(1)


func test_form_comes_before_pair_in_a_row_of_picks() -> void:
	var b := _build()
	_finish(b, &"dash")
	b.apply(b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == &"wide" and u.weight > 0.0 and u.mods[0].target == &"charge")[0])
	var rng := RandomNumberGenerator.new()
	var normal: UpgradeDef = b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == &"wide" and u.weight > 0.0)[0]
	for i in 2:  # 연달아 고르는 자리: 변형이 먼저, 짝패는 그다음 손
		var hand: Array[UpgradeDef] = [normal, normal, normal]
		var slot := FormSides.mix(b, hand)
		if slot == &"":
			PairCards.mix(b, {}, hand, rng)
		assert_str(String(hand[0].side)).is_equal("sweep")
		assert_bool(hand.any(func(u: UpgradeDef) -> bool: return u.pair.size() == 2)).is_false()


## 광개토식 틀 (완성은 side가 빈 셋째 패, 변형과 함께 얹힘): 순신 자료를 본떠 가짜로 만든다.
func _third_card_build() -> Array:
	var b := _build()
	b.hero.major_pool = b.hero.major_pool.duplicate(true)
	var fin: UpgradeDef = b.hero.major_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"sign_storm")[0]
	fin.side = &""  # 완성 = 쓸어버리기도 몰아치기도 아닌 셋째 패
	var two: Array[UpgradeDef] = []
	for s: StringName in [&"sweep", &"focus"]:
		var u := UpgradeDef.new()
		u.id = StringName("fake_" + String(s))
		u.title = "가짜 " + String(s)
		u.side = s
		u.form_of = &"tap"
		u.weight = 0.0
		u.max_stacks = 1
		var m := StatMod.new()
		m.target = &"tap"
		m.property = &"recut_time"
		m.op = StatMod.Op.ADD
		m.value = 1.0
		u.mods = [m]
		two.append(u)
		b.hero.major_pool.upgrades.append(u)
	return [b, fin, two]


func test_third_card_finish_comes_with_the_chosen_form() -> void:
	var parts := _third_card_build()
	var b: RunBuild = parts[0]
	var fin: UpgradeDef = parts[1]
	var two: Array = parts[2]
	_finish(b, &"tap")
	assert_int(int(b.picked.get(fin.id, 0))).is_equal(0)
	assert_bool(b.pending_forms.has(&"tap")).is_true()
	assert_object(FormSides.base_of(b.hero, &"tap")).is_same(fin)
	var normal: UpgradeDef = b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == &"wide" and u.weight > 0.0)[0]
	var hand: Array[UpgradeDef] = [normal, normal, normal]
	assert_str(String(FormSides.mix(b, hand))).is_equal("tap")
	assert_str(String(hand[0].side)).is_equal("sweep")
	assert_str(String(hand[1].side)).is_equal("focus")
	assert_object(hand[2]).is_same(normal)
	var before := float(b.hero.kit.tap.recut_time)
	b.apply(two[1])
	assert_int(int(b.picked.get(fin.id, 0))).is_equal(1)  # 완성이 함께 붙고
	assert_float(float(b.hero.kit.tap.recut_time) - before).is_equal_approx(1.0, 0.0001)  # 고른 변형 값이 얹힘
	assert_bool(b.pending_forms.has(&"tap")).is_false()


## 고른 몫 (chosen_mods)은 고른 변형과 함께 온다. 고르기 전에는 옆 칼질도 외줄기도 없다.
func test_the_chosen_share_comes_with_the_form() -> void:
	for k in 2:
		var b := _build()
		_finish(b, &"charge")
		var sk := b.hero.kit.charge as BladeStormSkill
		assert_int(sk.side_cuts).is_equal(0)
		var extra := sk.extra_cuts
		var deg := sk.side_deg
		b.apply(FormSides.cards(b.hero, &"charge")[k])
		assert_int(sk.side_cuts).is_equal(8 if k == 0 else 0)
		assert_int(sk.line_k).is_equal(0 if k == 0 else 1)
		assert_int(sk.extra_cuts).is_greater(extra)
		assert_bool(sk.side_deg > deg).is_equal(k == 0)


## 고른 변형은 입은 차례에 남아, 새 사본에 다시 입히면 (적장 사냥의 다음 전장) 고른 몫이 살고 같은 손이 다시 안 뜬다.
func _carry_keeps_the_auto_side(id: String) -> void:
	var seen := 0
	for slot: StringName in SLOTS:
		var b := _build_of(id)
		var two := FormSides.cards(b.hero, slot)
		if two.is_empty() or not SkillRows.on(b.hero):
			continue
		var auto := _auto_side(b.hero, slot)
		if auto == null:
			auto = two[0]  # 완성이 따로인 영웅: 쓸어버리기를 고른다
		seen += 1
		_finish(b, slot)
		b.apply(auto)
		assert_bool(b.order.has(auto.id)).override_failure_message("%s %s 차례에 없음" % [id, slot]).is_true()
		var again := _build_of(id)
		for card: StringName in b.order:
			again.apply(_card(again.hero, card))
		assert_str(String(again.form_taken.get(slot, &""))).is_equal(String(auto.id))
		assert_bool(again.pending_forms.has(slot)).is_false()
		for m in auto.mods + auto.chosen_mods:
			assert_that(again.target_of(m.target).get(m.property)).override_failure_message("%s %s.%s" % [id, slot, m.property]).is_equal(b.target_of(m.target).get(m.property))
	print("[form-carry] %s 변형 칸 %d" % [id, seen])
	var least: int = {"yi_sun_sin": 4, "sejong": 4, "shin_saimdang": 4, "gwanggaeto": 4}[id]  # 뜨는 칸 (빈 통과 금지)
	assert_int(seen).is_greater_equal(least)


func _build_of(id: String) -> RunBuild:
	var b := RunBuild.new()
	b.own = false
	b.hero = _hero(id).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	return b


func test_yi_chosen_form_is_carried() -> void:
	_carry_keeps_the_auto_side("yi_sun_sin")


func test_gwanggaeto_chosen_form_is_carried() -> void:
	_carry_keeps_the_auto_side("gwanggaeto")


func test_sejong_chosen_form_is_carried() -> void:
	_carry_keeps_the_auto_side("sejong")


func test_saimdang_chosen_form_is_carried() -> void:
	_carry_keeps_the_auto_side("shin_saimdang")


## 골라도 아무것도 안 바뀌는 패가 없다 (이어 베기·되짚어 베기에서 걸림, 메인 12-26).
func test_every_form_card_changes_something_when_chosen() -> void:
	var dead: Array[String] = []
	for id: String in ["yi_sun_sin", "sejong", "shin_saimdang", "gwanggaeto"]:
		var seen := 0
		for slot: StringName in SLOTS:
			for card: UpgradeDef in FormSides.cards(_hero(id), slot):
				var b := _build_of(id)
				if not SkillRows.on(b.hero):
					continue
				_finish(b, slot)
				var mine: UpgradeDef = b.hero.major_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == card.id)[0]
				var mods: Array = mine.mods + mine.chosen_mods
				var was := mods.map(func(m: StatMod) -> Variant: return b.target_of(m.target).get(m.property))
				b.own = mine.id == &"major_tide"  # 짝 상태는 고른 영웅의 판만 켠다
				b.apply(mine)
				seen += 1
				if mine.id == &"major_tide":  # 물살의 일은 시너지(yi_form_tide)도 맡는다: 고르면 켜진다
					assert_bool(SynergyState.is_active(&"yi_form_tide")).is_true()
					continue
				if was == mods.map(func(m: StatMod) -> Variant: return b.target_of(m.target).get(m.property)):
					dead.append("%s %s" % [id, mine.id])
		print("[form-change] %s 변형 %d장" % [id, seen])
		var least: int = {"yi_sun_sin": 8, "sejong": 8, "shin_saimdang": 8, "gwanggaeto": 8}[id]
		assert_int(seen).is_greater_equal(least)
	assert_array(dead).override_failure_message("골라도 아무것도 안 바뀌는 변형: %s" % str(dead)).is_empty()


## 패 id → 이 영웅의 경지 오름 능력치 또는 패.
func _card(hero: HeroData, id: StringName) -> UpgradeDef:
	return hero.level_up if hero.level_up and hero.level_up.id == id else BossRush.find(hero, id)


## 다 찬 파도격은 지난 길도 분신도 없다 (12-27 저절로 안 붙음). 분신은 '그림자 베기'를 골랐을 때만, 그때 지난 길은 꺼진다. 물살을 골라도 분신 없음 (메인 12-27).
func test_pado_shade_only_when_the_shadow_form_is_chosen() -> void:
	var b := _build()
	_finish(b, &"dash")
	var sk := b.hero.kit.dash as PadoSkill
	assert_float(sk.shade_ratio).is_equal(0.0)
	assert_float(sk.leave_path_time).is_equal(0.0)
	var two := FormSides.cards(b.hero, &"dash")
	var tide: UpgradeDef = two[0]
	var shadow: UpgradeDef = two[1]
	assert_str(String(shadow.id)).is_equal("major_trail")
	var b2 := _build()
	_finish(b2, &"dash")
	b2.apply(shadow)
	var sk2 := b2.hero.kit.dash as PadoSkill
	assert_float(sk2.shade_ratio).is_greater(0.0)
	assert_float(sk2.leave_path_time).is_equal(0.0)
	var b3 := _build()
	_finish(b3, &"dash")
	b3.apply(tide)
	var sk3 := b3.hero.kit.dash as PadoSkill
	assert_float(sk3.shade_ratio).is_equal(0.0)
	assert_float(sk3.leave_path_time).is_equal(4.0)


## 물살: 고르기 전·다른 변형(그림자 베기)을 고르면 꺼져 있고, 물살을 고르면 켜진다 (안 고른 사람에겐 변화 없음).
func test_tide_synergy_only_when_the_tide_form_is_chosen() -> void:
	SynergyState.reset()
	var b := _build()
	b.own = true
	_finish(b, &"dash")
	assert_bool(SynergyState.is_active(&"yi_form_tide")).is_false()
	var two := FormSides.cards(b.hero, &"dash")
	b.apply(two[1])  # 그림자 베기
	assert_bool(SynergyState.is_active(&"yi_form_tide")).is_false()
	SynergyState.reset()
	var b2 := _build()
	b2.own = true
	_finish(b2, &"dash")
	b2.apply(two[0])  # 물살
	assert_bool(SynergyState.is_active(&"yi_form_tide")).is_true()
	SynergyState.reset()


## 물살은 변형이라 켜질 때 '짝이 맞았다' 띠가 뜨지 않는다 (짝패 둘에는 그대로 뜬다).
func test_tide_form_shows_no_pair_banner_but_pair_cards_do() -> void:
	SynergyState.reset()
	var b := _build()
	b.own = true
	_finish(b, &"dash")
	b.apply(FormSides.cards(b.hero, &"dash")[0])
	assert_bool(SynergyState.is_active(&"yi_form_tide")).is_true()
	assert_int(SynergyState.announce.size()).is_equal(0)
	b.apply(b.hero.major_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"pair_wave")[0])
	assert_int(SynergyState.announce.size()).is_equal(1)
	SynergyState.reset()


## 같이 싸우는 영웅의 사본(own = false)에 패를 입혀도 고른 영웅의 짝 상태는 그대로 (켜진 것이 꺼지지도, 없던 것이 켜지지도 않는다).
func test_an_ally_copy_never_touches_the_chosen_heros_pairs() -> void:
	SynergyState.reset()
	var ally_yi := _build()
	_finish(ally_yi, &"dash")
	ally_yi.apply(FormSides.cards(ally_yi.hero, &"dash")[0])
	assert_array(SynergyState.active).is_empty()
	var mine := _build()
	mine.own = true
	_finish(mine, &"dash")
	mine.apply(FormSides.cards(mine.hero, &"dash")[0])
	var on := SynergyState.active.duplicate()
	assert_bool(SynergyState.is_active(&"yi_form_tide")).is_true()
	for id: String in ["yi_sun_sin", "gwanggaeto"]:
		var ally := _build_of(id)
		ally.apply(ally.hero.upgrade_pool.upgrades[0])
		assert_array(SynergyState.active).override_failure_message(id).is_equal(on)
	SynergyState.reset()
