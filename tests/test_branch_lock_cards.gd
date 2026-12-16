extends GdUnitTestSuite
## 갈래 잠금이 반대 갈래 일반 패를 막는다 (사용자 12-15 버그 보고 "카드패 고정 안 돼, 반대 테크 막는 거").
## 20.4까지는 잠겨도 반대 갈래 일반 패가 그대로 떴다 (잠긴 갈래 ×2, 반대 갈래는 변형만 닫힘).
## 네 영웅 × 두 갈래: 잠근 뒤 뽑기 20번 (잠긴 갈래 패가 있으면 그것을 고름) — 반대 갈래 패 수를 [branch-lock] 줄로 남긴다.

const HEROES := [
	preload("res://data/heroes/yi_sun_sin.tres"),
	preload("res://data/heroes/gwanggaeto.tres"),
	preload("res://data/heroes/sejong.tres"),
	preload("res://data/heroes/shin_saimdang.tres"),
]
const DRAWS := 20

var rules: UpgradeFormsData
var keep := {}


func before_test() -> void:
	rules = UpgradeFormsData.get_default()
	keep = {"lock_on": rules.lock_on, "lock_at": rules.lock_at, "lock_shuts_cards": rules.lock_shuts_cards,
		"lock_extra_stacks": rules.lock_extra_stacks}
	rules.lock_on = true


func after_test() -> void:
	for k in keep:
		rules.set(k, keep[k])


## 이 갈래 일반 패로 lock_at장을 채운 stacks (패마다 한 장씩 돌아가며).
func _lock_stacks(pool: UpgradePool, br: BranchDef) -> Dictionary:
	var cards := pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u and u.branch == br.id and u != br.reward)
	var stacks := {}
	var i := 0
	while BranchReward.count(pool, br, stacks) < rules.lock_at:
		var u: UpgradeDef = cards[i % cards.size()]
		stacks[u.id] = int(stacks.get(u.id, 0)) + 1
		i += 1
	return stacks


## 다 찬 단계: 갈래 일반 패는 잠기면 한 단계 더 (lock_extra_stacks, 12-16 '가')까지 채운다.
func _full(u: UpgradeDef) -> int:
	return u.max_stacks + (rules.lock_extra_stacks if u.branch != &"" and u.max_stacks > 1 else 0)


## 잠근 뒤 DRAWS번 뽑기: [반대 갈래 패 수, 반대 갈래 패가 낀 뽑기 수, 빈 뽑기 수, 메우기 뽑기 수].
## 메우기 = 기본 보상 패(FillerCards.top_up, 12-15 '나')가 한 장이라도 낀 뽑기 — 게임 길과 같이 roll 뒤에 채운다.
func _draws(pool: UpgradePool, br: BranchDef, seed_v: int) -> Array[int]:
	var stacks := _lock_stacks(pool, br)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var opp := 0
	var with_opp := 0
	var empty := 0
	var fill := 0
	for d in DRAWS:
		if d == 0:
			assert_str(String(BranchLock.locked(pool, stacks))).is_equal(String(br.id))
		var hand := FillerCards.top_up(pool.roll(rng, stacks, 3), 3)
		if hand.is_empty():
			empty += 1
			continue
		var n := hand.filter(func(u: UpgradeDef) -> bool: return u.branch != &"" and u.branch != br.id).size()
		opp += n
		with_opp += 1 if n > 0 else 0
		fill += 1 if hand.any(func(u: UpgradeDef) -> bool: return u is FillerCard) else 0
		var pick: UpgradeDef = hand[0]
		for u in hand:
			if u.branch == br.id:
				pick = u
				break
		stacks[pick.id] = int(stacks.get(pick.id, 0)) + 1
	return [opp, with_opp, empty, fill]


func test_locked_branch_shuts_the_other_branch_cards_for_every_hero() -> void:
	var old_total := 0
	for hero in HEROES:
		var pool: UpgradePool = hero.upgrade_pool
		assert_int(pool.branches.size()).is_equal(2)
		for br in pool.branches:
			for seed_v in [1, 2, 3]:
				rules.lock_shuts_cards = false  # 20.4 동작
				var old := _draws(pool, br, seed_v)
				rules.lock_shuts_cards = true
				var now := _draws(pool, br, seed_v)
				print("[branch-lock] %s %s seed %d: 20.4 반대 패 %d장 (뽑기 %d/%d번) -> 고침 %d장 (뽑기 %d/%d번), 빈 뽑기 %d, 메우기 %d" % [
					hero.id, br.id, seed_v, old[0], old[1], DRAWS, now[0], now[1], DRAWS, now[2], now[3]])
				old_total += old[0]
				assert_int(now[0]).is_equal(0)
				assert_int(now[1]).is_equal(0)
				assert_int(now[2]).is_equal(0)  # 고르기를 버리는 빈 뽑기 없음
	assert_int(old_total).is_greater(0)  # 예전 동작은 반대 패가 떴다 (재현)


func test_blocks_only_the_other_branch_and_not_shared_cards() -> void:
	var pool: UpgradePool = HEROES[0].upgrade_pool
	var wave: BranchDef = pool.branches.filter(func(b: BranchDef) -> bool: return b.id == &"wave")[0]
	var stacks := _lock_stacks(pool, wave)
	for u in pool.upgrades:
		var expect := u.branch != &"" and u.branch != &"wave"
		assert_bool(BranchLock.blocks(pool, u, stacks)).override_failure_message(String(u.id)).is_equal(expect)
	rules.lock_shuts_cards = false
	for u in pool.upgrades:
		assert_bool(BranchLock.blocks(pool, u, stacks)).is_false()


func test_no_lock_no_block() -> void:
	var pool: UpgradePool = HEROES[0].upgrade_pool
	var stacks := {&"pado_more": 1, &"haeryong_wide": 1}
	for u in pool.upgrades:
		assert_bool(BranchLock.blocks(pool, u, stacks)).is_false()
	rules.lock_on = false
	var wave: BranchDef = pool.branches.filter(func(b: BranchDef) -> bool: return b.id == &"wave")[0]
	var locked := _lock_stacks(pool, wave)
	for u in pool.upgrades:
		assert_bool(BranchLock.blocks(pool, u, locked)).is_false()


func test_when_the_pool_runs_dry_filler_cards_fill_not_shut_cards() -> void:
	var pool: UpgradePool = HEROES[0].upgrade_pool
	var wave: BranchDef = pool.branches.filter(func(b: BranchDef) -> bool: return b.id == &"wave")[0]
	var stacks := {}
	for u in pool.upgrades:  # 물결·공용 패를 다 채움 — 칼 패만 남음 (닫힘)
		if u.branch != &"blade":
			stacks[u.id] = _full(u)
	stacks[wave.reward.id] = wave.reward.max_stacks  # 물결 간판도 이미 가짐 (upgrades 밖, BranchReward.inject가 넣는 패)
	assert_str(String(BranchLock.locked(pool, stacks))).is_equal("wave")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var rolled := pool.roll(rng, stacks, 3)
	assert_int(rolled.size()).is_equal(0)  # 닫힌 칼 패로 채우지 않는다 (12-15 '나')
	var hand := FillerCards.top_up(rolled, 3)
	assert_int(hand.size()).is_equal(FillerCards.get_default().cards.size())
	for u in hand:
		assert_bool(u is FillerCard).is_true()


## 잠긴 갈래·공용 패가 두 장만 남으면: 반대 갈래로 채우지 않고 두 장만 (빈 칸 없이 패 화면이 두 장을 가운데로 늘어놓는다).
func test_short_hand_stays_short_and_lays_out_without_gaps() -> void:
	var pool: UpgradePool = HEROES[0].upgrade_pool
	var stacks := {}
	var left := 0
	for u in pool.upgrades:  # 칼 패는 0, 물결·공용은 두 장만 남기고 다 채움
		if u.branch == &"blade":
			continue
		if left < 2 and u.max_stacks > 1 and u.branch == &"":
			stacks[u.id] = u.max_stacks - 1
			left += 1
		else:
			stacks[u.id] = _full(u)
	for br in pool.branches:
		if br.id == &"wave":
			stacks[br.reward.id] = br.reward.max_stacks  # 물결 간판도 이미 가짐 (안 그러면 inject가 한 자리 더함)
	assert_str(String(BranchLock.locked(pool, stacks))).is_equal("wave")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var hand := pool.roll(rng, stacks, 3)
	assert_int(hand.size()).is_equal(2)
	for u in hand:
		assert_bool(BranchLock.blocks(pool, u, stacks)).is_false()
	var full := FillerCards.top_up(hand, 3)  # 게임 길: 남은 한 자리는 기본 보상 패
	assert_int(full.size()).is_equal(3)
	assert_bool(full[2] is FillerCard).is_true()
	var cards: UpgradeCards = auto_free(UpgradeCards.new())
	add_child(cards)
	cards.set_anchors_preset(Control.PRESET_TOP_LEFT)  # _ready의 전체 채움 고정을 풀어 크기를 정한다
	cards.size = Vector2(1080, 1920)
	cards.open(hand, false, stacks)
	var a := cards.card_rect(0)
	var b := cards.card_rect(1)
	assert_bool(Rect2(Vector2.ZERO, cards.size).encloses(a) and Rect2(Vector2.ZERO, cards.size).encloses(b)).is_true()
	assert_float(b.position.x).is_greater(a.end.x)  # 겹치지 않음
	assert_float(absf((a.position.x - 0.0) - (cards.size.x - b.end.x))).is_less(1.0)  # 가운데
	assert_int(cards.card_at(a.get_center())).is_equal(0)
	assert_int(cards.card_at(b.get_center())).is_equal(1)
	remove_child(cards)


## 게임 길 (useful 거름)으로 열린 패가 하나도 안 남으면 닫힌 패로 메운다 — 빈 고르기 없음.
func test_game_filter_leaving_nothing_gives_filler_cards() -> void:
	var pool: UpgradePool = HEROES[0].upgrade_pool
	var wave: BranchDef = pool.branches.filter(func(b: BranchDef) -> bool: return b.id == &"wave")[0]
	var stacks := _lock_stacks(pool, wave)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var rolled := pool.roll(rng, stacks, 3, func(u: UpgradeDef) -> bool: return u.branch == &"blade")  # 물결·공용은 다 헛됨, 칼은 닫힘
	assert_int(rolled.size()).is_equal(0)
	var hand := FillerCards.top_up(rolled, 3)
	assert_int(hand.size()).is_greater(0)  # 빈 고르기 없음
	for u in hand:
		assert_bool(u is FillerCard).is_true()
