extends GdUnitTestSuite
## 강화 패 갈래 (사용자 12-08 카드 개편 '가' 조각 1): 영웅마다 갈래 둘, 기술 패는 모두 한 갈래, 공용 패(발놀림·막기·평타)는 갈래 없음.
## 순신 물결(2·4번)/칼(1·3번) 꼴: 2번 내닫기 뒤·4번 모으기 = 첫 갈래, 1번 4타·3번 반격 = 둘째 갈래.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func _pool(id: String) -> UpgradePool:
	return (load("res://data/heroes/%s.tres" % id) as HeroData).upgrade_pool


func test_each_hero_has_two_named_branches() -> void:
	for id in HEROES:
		var p := _pool(id)
		assert_int(p.branches.size()).override_failure_message(id).is_equal(2)
		assert_str(p.branches[0].title).is_not_empty()
		assert_str(p.branches[1].title).is_not_empty()
		assert_bool(p.branches[0].id != p.branches[1].id).is_true()
		for b in p.branches:  # 빨강은 적 경고 전용
			assert_bool(b.color.r > 0.85 and b.color.g < 0.4 and b.color.b < 0.4).override_failure_message("%s %s red" % [id, b.id]).is_false()


func test_skill_cards_belong_to_the_slot_branch() -> void:
	for id in HEROES:
		var p := _pool(id)
		var a := p.branches[0].id
		var b := p.branches[1].id
		for u in p.upgrades:
			var t: StringName = u.mods[0].target
			var prop: StringName = u.mods[0].property
			var want := &""
			if t in [&"dash", &"charge"] or (t == &"kit" and prop == &"full_charge_time"):
				want = a
			elif t in [&"tap", &"counter"] or (t == &"kit" and prop == &"counter_window"):
				want = b
			assert_str(String(u.branch)).override_failure_message("%s %s" % [id, u.id]).is_equal(String(want))
			if want != &"":
				assert_object(p.branch_of(u)).is_not_null()
			else:
				assert_object(p.branch_of(u)).is_null()


func test_each_branch_has_enough_cards_for_three() -> void:
	for id in HEROES:
		var p := _pool(id)
		for br in p.branches:
			var n := 0
			for u in p.upgrades:
				if u.branch == br.id:
					n += u.max_stacks
			assert_int(n).override_failure_message("%s %s" % [id, br.id]).is_greater_equal(3)


func test_branch_names_translate() -> void:
	Loc.apply(Loc.EN)
	for id in HEROES:
		for br in _pool(id).branches:
			assert_str(Loc.t(br.title)).override_failure_message(br.title).is_not_equal(br.title)
	Loc.apply(Loc.KO)
