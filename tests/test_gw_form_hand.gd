extends CardsV4Rig
## 광개토 변형 여덟 (32): 두 줄을 다 채워도 아무것도 저절로 안 붙고, 다음 손에 쓸어버리기·몰아치기 두 장이 실제로 뜬다. 고르면 완성과 함께 얹히고 닫힌다.

const PAIRS := {&"tap": [&"earth_split", &"quake_rock"], &"dash": [&"trail_spread", &"trail_final"],
	&"charge": [&"bolt_leap", &"bolt_pillar"], &"counter": [&"conq_spread", &"conq_seal"]}


func _finished(slot: StringName) -> RunBuild:
	SkillGrowthData.mode = 0
	var rb := _build(GW)
	for row: StringName in [&"wide", &"many"]:
		for i in SkillRows.full():
			rb.apply(_row(rb, slot, row))
	return rb


func _row(rb: RunBuild, slot: StringName, row: StringName) -> UpgradeDef:
	return rb.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == slot)[0]


func _hand(rb: RunBuild) -> Array[UpgradeDef]:
	var plain := _row(rb, &"tap", &"wide")
	var hand: Array[UpgradeDef] = [plain, plain, plain]
	return hand


func test_all_eight_come_to_the_hand_when_a_skill_is_finished() -> void:
	for slot: StringName in PAIRS:
		var rb := _finished(slot)
		var base := FormSides.base_of(rb.hero, slot)
		assert_int(int(rb.picked.get(base.id, 0))).override_failure_message("완성 %s" % slot).is_equal(0)  # 저절로 안 붙는다
		var hand := _hand(rb)
		assert_str(String(FormSides.mix(rb, hand))).is_equal(String(slot))
		assert_int(hand.size()).is_equal(3)
		assert_str(String(hand[0].id)).is_equal(String(PAIRS[slot][0]))
		assert_str(String(hand[1].id)).is_equal(String(PAIRS[slot][1]))
		assert_str(String(hand[2].side)).is_equal("")
		for u in hand.slice(0, 2):
			assert_int(u.line.replace(" ", "").length()).override_failure_message(u.line).is_less_equal(12)


func test_picking_one_changes_the_skill_and_closes_the_other() -> void:
	for slot: StringName in PAIRS:
		for k in 2:
			var rb := _finished(slot)
			var hand := _hand(rb)
			FormSides.mix(rb, hand)
			var u := hand[k]
			var sk := rb.hero.kit.get(slot) as SkillDef
			var was := u.mods.map(func(m: StatMod) -> Variant: return sk.get(m.property))
			rb.apply(u)
			assert_int(int(rb.picked.get(FormSides.base_of(rb.hero, slot).id, 0))).is_equal(1)  # 완성은 고른 변형과 함께
			assert_array(u.mods.map(func(m: StatMod) -> Variant: return sk.get(m.property))).override_failure_message(String(u.id)).is_not_equal(was)
			assert_bool(FormPick.closed(rb.hero.major_pool, hand[1 - k], rb.picked)).is_true()
			assert_str(String(FormSides.mix(rb, _hand(rb)))).is_equal("")
