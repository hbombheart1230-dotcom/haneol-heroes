extends GdUnitTestSuite
## 갈래 잠금 12-16 (메인 1a·1b):
## 1a 큰 변형(정예 패)도 기술의 갈래를 갖고, 잠기면 반대 갈래 큰 변형·형 칸은 뜨지 않는다 (사용자: 사임당 잠근 뒤에도 발묵·화폭 큰 변형).
## 1b 잠긴 갈래 일반 패는 한 단계 더 (lock_extra_stacks) — 판 끝에 잠긴 갈래가 바닥나 공용(빠르기) 패만 남던 것 (사용자: 광개토).

const HEROES := [
	preload("res://data/heroes/yi_sun_sin.tres"),
	preload("res://data/heroes/gwanggaeto.tres"),
	preload("res://data/heroes/sejong.tres"),
	preload("res://data/heroes/shin_saimdang.tres"),
]
const SLOTS := [&"tap", &"dash", &"charge", &"counter"]

var rules: UpgradeFormsData
var keep := {}


func before_test() -> void:
	rules = UpgradeFormsData.get_default()
	keep = {"forms_on": rules.forms_on, "lock_on": rules.lock_on, "lock_shuts_cards": rules.lock_shuts_cards,
		"lock_extra_stacks": rules.lock_extra_stacks}
	rules.forms_on = true
	rules.lock_on = true
	rules.lock_shuts_cards = true
	rules.lock_extra_stacks = 1


func after_test() -> void:
	for k in keep:
		rules.set(k, keep[k])


## 일반 패 중 이 기술 칸을 건드리는 패의 갈래.
func _slot_branch(pool: UpgradePool, slot: StringName) -> StringName:
	for u in pool.upgrades:
		if u and u.branch != &"":
			for m in u.mods:
				if m.target == slot:
					return u.branch
	return &""


## 이 갈래 일반 패로 잠근 stacks.
func _lock(pool: UpgradePool, branch: StringName) -> Dictionary:
	var cards := pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u and u.branch == branch and u.max_stacks > 1)
	var stacks := {}
	var i := 0
	while BranchLock.locked(pool, stacks) != branch:
		var u: UpgradeDef = cards[i % cards.size()]
		stacks[u.id] = int(stacks.get(u.id, 0)) + 1
		i += 1
	return stacks


func test_every_big_card_has_the_branch_of_its_skill() -> void:
	for h in HEROES:
		var hero: HeroData = h
		for u in hero.major_pool.upgrades:
			var slot := &""
			for m in u.mods:
				if SLOTS.has(m.target):
					slot = m.target
			assert_str(String(slot)).override_failure_message("%s 기술 칸 없음" % u.id).is_not_empty()
			assert_str(String(u.branch)).override_failure_message("%s 갈래" % u.id).is_equal(String(_slot_branch(hero.upgrade_pool, slot)))


func test_locked_hero_gets_no_other_branch_big_cards() -> void:
	for h in HEROES:
		var hero: HeroData = h
		for br in hero.upgrade_pool.branches:
			var stacks := _lock(hero.upgrade_pool, br.id)
			var rng := RandomNumberGenerator.new()
			rng.seed = 11
			var seen := 0
			for i in 40:
				for u in FormPick.roll(hero.major_pool, rng, stacks, 3, hero.upgrade_pool):
					seen += 1
					assert_str(String(u.branch)).override_failure_message("%s %s 잠금에 %s" % [hero.id, br.id, u.id]).is_equal(String(br.id))
			assert_int(seen).override_failure_message("%s %s 잠금: 큰 변형이 하나도 안 뜸" % [hero.id, br.id]).is_greater(0)


func test_without_lock_pool_big_cards_roll_as_before() -> void:
	var hero: HeroData = HEROES[3]
	var stacks := _lock(hero.upgrade_pool, &"critter")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var branches := {}
	for i in 40:
		for u in FormPick.roll(hero.major_pool, rng, stacks, 3):
			branches[u.branch] = true
	assert_int(branches.size()).is_equal(2)  # 잠금을 안 보면 두 갈래 다


func test_locked_branch_cards_get_one_more_step() -> void:
	var pool: UpgradePool = HEROES[1].upgrade_pool
	var stacks := _lock(pool, &"earth")
	for u in pool.upgrades:
		var want := u.max_stacks
		if u.branch == &"earth" and u.max_stacks > 1:
			want += 1
		assert_int(BranchLock.top(pool, u, stacks)).override_failure_message(String(u.id)).is_equal(want)
	rules.lock_extra_stacks = 0
	for u in pool.upgrades:
		assert_int(BranchLock.top(pool, u, stacks)).is_equal(u.max_stacks)


func test_roll_offers_a_locked_card_past_its_old_max() -> void:
	var pool: UpgradePool = HEROES[1].upgrade_pool
	var stacks := _lock(pool, &"earth")
	var quake: UpgradeDef = pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"quake_wide")[0]
	stacks[quake.id] = quake.max_stacks
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var seen := false
	for i in 60:
		if pool.roll(rng, stacks, 3).has(quake):
			seen = true
	assert_bool(seen).is_true()
	stacks[quake.id] = quake.max_stacks + 1
	for i in 60:
		assert_bool(pool.roll(rng, stacks, 3).has(quake)).is_false()
