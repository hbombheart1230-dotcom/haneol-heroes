extends GdUnitTestSuite
## 갈래 변형 보장 (사용자 12-08 카드 개편 '가', 조각 3): 같은 갈래 3장 → 다음 고르기에 갈래 변형이 반드시 한 자리.


func _card(id: StringName, branch: StringName, max_stacks: int = 3) -> UpgradeDef:
	var u := UpgradeDef.new()
	u.id = id
	u.branch = branch
	u.max_stacks = max_stacks
	return u


## 갈래 a(a1·a2)·b(b1·b2)·공용(c), a에만 갈래 변형 ra.
func _pool() -> UpgradePool:
	var p := UpgradePool.new()
	p.upgrades = [_card(&"a1", &"a"), _card(&"a2", &"a"), _card(&"b1", &"b"), _card(&"b2", &"b"), _card(&"c", &"")]
	var ba := BranchDef.new()
	ba.id = &"a"
	ba.title = "물결"
	ba.reward = _card(&"ra", &"a", 1)
	var bb := BranchDef.new()
	bb.id = &"b"
	bb.title = "칼"
	p.branches = [ba, bb]
	return p


func test_count_sums_branch_stacks_only() -> void:
	var p := _pool()
	assert_int(BranchReward.count(p, p.branches[0], {&"a1": 2, &"a2": 1, &"b1": 3, &"c": 1})).is_equal(3)
	assert_int(BranchReward.count(p, p.branches[1], {&"a1": 2, &"b1": 1})).is_equal(1)


func test_due_only_from_three_and_only_once() -> void:
	var p := _pool()
	assert_object(BranchReward.due(p, {&"a1": 2})).is_null()
	assert_object(BranchReward.due(p, {&"a1": 2, &"a2": 1})).is_same(p.branches[0].reward)
	assert_object(BranchReward.due(p, {&"a1": 2, &"a2": 1, &"ra": 1})).is_null()  # 이미 고름
	assert_object(BranchReward.due(p, {&"b1": 3, &"b2": 3})).is_null()  # 갈래 변형이 없는 갈래


func test_roll_always_offers_it_once_due() -> void:
	var p := _pool()
	var stacks := {&"a1": 2, &"a2": 1}
	for seed_v in 30:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_v
		var got := p.roll(rng, stacks, 3)
		assert_int(got.size()).is_equal(3)
		assert_int(got.count(p.branches[0].reward)).is_equal(1)
		assert_object(got[0]).is_same(p.branches[0].reward)  # 맨 앞 (첫 장 고르는 시뮬·봇도 받게)


func test_inject_replaces_another_branch_and_adds_when_room() -> void:
	var p := _pool()
	var stacks := {&"a1": 3}
	var full: Array[UpgradeDef] = [p.upgrades[1], p.upgrades[2], p.upgrades[4]]  # a2, b1, c
	var out := BranchReward.inject(p, full, stacks, 3)
	assert_int(out.size()).is_equal(3)
	assert_bool(out.has(p.upgrades[1])).is_true()  # 같은 갈래 a2는 남김
	assert_bool(out.has(p.upgrades[4])).is_false()  # 맨 뒤 다른 갈래(공용 c)를 뺌
	assert_object(out[0]).is_same(p.branches[0].reward)
	var short: Array[UpgradeDef] = [p.upgrades[2]]
	assert_int(BranchReward.inject(p, short, stacks, 3).size()).is_equal(2)


func test_useful_filter_can_hold_it_back() -> void:
	var p := _pool()
	assert_object(BranchReward.due(p, {&"a1": 3}, func(_u: UpgradeDef) -> bool: return false)).is_null()


func test_hint_counts_toward_the_reward() -> void:
	var p := _pool()
	var a1: UpgradeDef = p.upgrades[0]
	assert_str(UpgradeCardHints.branch_line(a1, p, {&"a2": 1}, 1)).is_equal(Loc.t("%s %d/%d · %d장이면 갈래 변형") % ["물결", 2, 3, 3])
	assert_str(UpgradeCardHints.branch_line(a1, p, {&"a2": 2}, 1)).is_equal(Loc.t("다음 고르기에 %s 갈래 변형") % "물결")
	assert_str(UpgradeCardHints.branch_line(p.branches[0].reward, p, {}, 1)).is_equal(Loc.t("%s 갈래 변형") % "물결")
	assert_str(UpgradeCardHints.branch_line(p.upgrades[2], p, {}, 1)).is_empty()  # 갈래 변형이 없는 갈래는 셈을 안 보임


func test_heroes_without_reward_data_roll_as_before() -> void:
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		var pool := (load("res://data/heroes/%s.tres" % id) as HeroData).upgrade_pool
		var big := {}
		for u in pool.upgrades:
			big[u.id] = u.max_stacks - 1
		var r := BranchReward.due(pool, big)
		assert_bool(r == null or pool.branches.any(func(b: BranchDef) -> bool: return b.reward == r)).is_true()
		for br in pool.branches:
			if br.reward == null:
				assert_bool(r != null and r.branch == br.id).is_false()
