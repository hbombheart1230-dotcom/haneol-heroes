extends GdUnitTestSuite
## 패가 모자랄 때의 손 (32, 12-27 사용자 "막판가니 풀벌레만 나오고 약초나오고"): 기술 패가 넉넉하면 기본 패는 한 장, 모자라면 약초보다 먼저
## 남은 기본 패, 약초·덧막기는 더 먹을 것이 없을 때만. 사임당의 걸음·기 모으기 패는 다른 영웅과 같은 값.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]

var _mode: int


func before_test() -> void:
	_mode = SkillGrowthData.mode
	SkillGrowthData.mode = 0


func after_test() -> void:
	SkillGrowthData.mode = _mode
	Loc.apply(Loc.KO)


func _pool(hero: String) -> UpgradePool:
	return (load("res://data/heroes/%s.tres" % hero) as HeroData).upgrade_pool


func _open(pool: UpgradePool) -> Array:
	return pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.weight > 0.0)


## 모두 끝까지 고른 상태에서 leave 패만 비운다.
func _full_but(pool: UpgradePool, leave: Array) -> Dictionary:
	var out := {}
	for u: UpgradeDef in _open(pool):
		if not leave.has(u.id):
			out[u.id] = BranchLock.top(pool, u, out)
	return out


func _hand(pool: UpgradePool, stacks: Dictionary, seed_value: int) -> Array[UpgradeDef]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return FillerCards.top_up(pool.roll(rng, stacks, 3), 3, rng)


func _count(hand: Array[UpgradeDef], ok: Callable) -> int:
	return hand.filter(ok).size()


func test_one_basic_while_skill_cards_are_plenty() -> void:
	for h: String in HEROES:
		for s in 60:
			var hand := _hand(_pool(h), {}, s)
			assert_int(hand.size()).is_equal(3)
			assert_int(_count(hand, UpgradePool.is_basic)).override_failure_message("%s 씨앗 %d" % [h, s]).is_less_equal(1)


## 기술 패 하나와 기본 패가 남으면: 기술 하나 + 기본 둘 (서로 다른 패), 약초 없음.
func test_second_basic_comes_before_the_herb() -> void:
	for h: String in HEROES:
		var pool := _pool(h)
		var basics: Array = _open(pool).filter(UpgradePool.is_basic).map(func(u: UpgradeDef) -> StringName: return u.id)
		var skill: UpgradeDef = _open(pool).filter(func(u: UpgradeDef) -> bool: return u.row != &"")[0]
		assert_int(basics.size()).override_failure_message(h).is_greater_equal(4)
		for s in 30:
			var hand := _hand(pool, _full_but(pool, basics + [skill.id]), s)
			assert_bool(hand.has(skill)).is_true()
			assert_int(_count(hand, UpgradePool.is_basic)).override_failure_message("%s 씨앗 %d" % [h, s]).is_equal(2)
			assert_object(hand[0]).is_not_same(hand[1])
			assert_object(hand[1]).is_not_same(hand[2])


## 기술 패를 다 먹었으면 평소 패 셋까지 (32, 메인 12-27).
func test_three_basics_when_every_skill_is_full() -> void:
	for h: String in HEROES:
		var pool := _pool(h)
		var basics: Array = _open(pool).filter(UpgradePool.is_basic).map(func(u: UpgradeDef) -> StringName: return u.id)
		for s in 30:
			var hand := _hand(pool, _full_but(pool, basics), s)
			assert_int(hand.size()).is_equal(3)
			assert_int(_count(hand, UpgradePool.is_basic)).override_failure_message("%s 씨앗 %d" % [h, s]).is_equal(3)
			assert_bool(hand[0] != hand[1] and hand[1] != hand[2] and hand[0] != hand[2]).is_true()


## 막판 쏠림 (메인 12-27): 첫 기술이 완성된 뒤에는 한 손의 기술 패가 한 기술로만 겹치지 않는다. 다른 기술이 다 찼으면 겹쳐도 그대로.
func test_late_hand_mixes_skills() -> void:
	for mode in 3:
		SkillGrowthData.mode = mode
		for h: String in HEROES:
			var pool := _pool(h)
			var of := func(slot: StringName) -> Array: return _open(pool).filter(func(u: UpgradeDef) -> bool: return u.row != &"" and u.mods[0].target == slot)
			var tap: Array = of.call(&"tap")
			var dash: Array = of.call(&"dash")
			var early := {dash[0].id: 2}
			var late := {tap[0].id: SkillRows.full(), tap[1].id: SkillRows.full(), dash[0].id: 2}
			var only := _full_but(pool, [dash[0].id, dash[1].id])
			var before := 0
			for s in 200:
				var a := _hand(pool, early, s)
				before += int(a.has(dash[0]) and a.has(dash[1]) and _count(a, func(u: UpgradeDef) -> bool: return u.row != &"") == 2)
				var slots := {}
				var hand := _hand(pool, late, s)
				assert_int(hand.size()).is_equal(3)
				for u in hand:
					if u.row != &"":
						slots[u.mods[0].target] = true
				assert_int(slots.size()).override_failure_message("%s 난이도 %d 씨앗 %d" % [h, mode, s]).is_greater_equal(2)
				assert_bool(hand[0] != hand[1] and hand[1] != hand[2] and hand[0] != hand[2]).is_true()
			assert_int(before).override_failure_message("%s: 완성 앞은 예전 그대로" % h).is_greater(0)
			var last := _hand(pool, only, 1)
			assert_bool(last.has(dash[0]) and last.has(dash[1])).is_true()


## 약초는 빈 자리만큼만: 기술 하나 + 기본 하나 남음 → 하나, 아무것도 안 남음 → 약초·덧막기 둘.
func test_herbs_only_when_nothing_else_is_left() -> void:
	for h: String in HEROES:
		var pool := _pool(h)
		var skill: UpgradeDef = _open(pool).filter(func(u: UpgradeDef) -> bool: return u.row != &"")[0]
		for s in 10:
			var hand := _hand(pool, _full_but(pool, [skill.id, &"vitality"]), s)
			assert_int(_count(hand, func(u: UpgradeDef) -> bool: return u is FillerCard)).override_failure_message(h).is_equal(1)
			var none := _hand(pool, _full_but(pool, []), s)
			assert_int(none.size()).is_equal(2)
			assert_bool(none.all(func(u: UpgradeDef) -> bool: return u is FillerCard)).is_true()


## 사임당의 새 기본 패 둘: 다른 영웅의 같은 패와 값·장 수·글이 같고, 실제로 바뀐다.
func test_saimdang_walk_and_charge_cards_match_the_others() -> void:
	var find := func(pool: UpgradePool, id: StringName) -> UpgradeDef: return pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == id)[0]
	var hero := (load("res://data/heroes/shin_saimdang.tres") as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as HeroData
	var b := RunBuild.new()
	b.own = false
	b.hero = hero
	var walk := hero.move_speed
	var charge := hero.kit.full_charge_time
	for row: Array in [[&"canvas_fast", &"star_fast"], [&"swift", &"swift"]]:
		var mine: UpgradeDef = find.call(_pool("shin_saimdang"), row[0])
		var other: UpgradeDef = find.call(_pool("sejong"), row[1])
		assert_float(mine.weight).is_equal(other.weight)
		assert_int(mine.max_stacks).is_equal(other.max_stacks)
		assert_float(mine.mods[0].value).is_equal(other.mods[0].value)
		assert_str(mine.word + mine.who + mine.line).is_equal(other.word + other.who + other.line)
		assert_bool(b.apply(mine)).is_true()
	assert_float(hero.move_speed).is_equal_approx(walk * 1.1, 0.01)
	assert_float(hero.kit.full_charge_time).is_equal_approx(charge * 0.843, 0.001)


func test_saimdang_new_cards_have_english() -> void:
	Loc.apply(Loc.EN)
	var hangul := RegEx.create_from_string("[가-힣]")
	for u: UpgradeDef in _pool("shin_saimdang").upgrades:
		if u.id in [&"canvas_fast", &"swift"]:
			for t: String in [u.word, u.who, u.line, u.title, u.description]:
				assert_object(hangul.search(Loc.t(t))).override_failure_message(t).is_null()
