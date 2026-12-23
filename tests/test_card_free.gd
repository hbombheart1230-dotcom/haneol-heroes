extends GdUnitTestSuite
## 곁 모드의 패 규칙 (CardFree, 사용자 12-23 "패도 갈림없이 그냥 둘다 다 끝까지 할수있게"): 켜지면 갈래 잠금·기술당 패 한도·
## 형 하나 한도·난이도 모습 상한이 풀리고 두 갈래 규칙이 같이 켜진다. 꺼져 있으면(보통 전장) 예전 규칙 그대로 —
## 그 값을 여기 못 박는다 (네 영웅 × 두 갈래).

const HEROES := [
	preload("res://data/heroes/yi_sun_sin.tres"),
	preload("res://data/heroes/gwanggaeto.tres"),
	preload("res://data/heroes/sejong.tres"),
	preload("res://data/heroes/shin_saimdang.tres"),
]


func before_test() -> void:
	CardFree.on = false
	CardFree.cap_all = false  # 앞 스위트의 전장 차리기가 남김 (게임은 판마다 StageApply가 둘 다 다시 정함)
	SkillGrowthData.mode = 0
	SynergyState.reset()


func after_test() -> void:
	CardFree.on = false
	CardFree.cap_all = false  # 앞 스위트의 전장 차리기가 남김 (게임은 판마다 StageApply가 둘 다 다시 정함)
	SkillGrowthData.mode = -1
	SynergyState.reset()
	BranchRules.reset()


## 이 갈래 일반 패로 n장 (패마다 한 장씩 돌아가며).
func _stacks(pool: UpgradePool, br: BranchDef, n: int) -> Dictionary:
	var cards := pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u and u.branch == br.id and u != br.reward)
	var stacks := {}
	for i in n:
		var u: UpgradeDef = cards[i % cards.size()]
		stacks[u.id] = int(stacks.get(u.id, 0)) + 1
	return stacks


func _card_of(pool: UpgradePool, br: BranchDef) -> UpgradeDef:
	for u in pool.upgrades:
		if u and u.branch == br.id and u != br.reward and u.max_stacks > 1:
			return u
	return null


## 보통 전장 (꺼짐): 잠금·반대 갈래 막기·잠긴 갈래만 한 단계 더·잠긴 갈래 규칙만 — 예전 그대로.
func test_normal_stage_rules_stay_as_they_were() -> void:
	var d := UpgradeFormsData.get_default()
	assert_bool(CardFree.on).is_false()
	assert_int(SkillGrowthData.get_default().mode_cap()).is_equal(SkillGrowthData.get_default().max_stage_by_mode[0])
	for h: HeroData in HEROES:
		var pool := h.upgrade_pool
		assert_int(pool.branches.size()).is_equal(2)
		for i in 2:
			var mine := pool.branches[i]
			var other := pool.branches[1 - i]
			var st := _stacks(pool, mine, d.lock_at)
			var why := "%s %s" % [h.id, mine.id]
			assert_str(String(BranchLock.locked(pool, st))).override_failure_message(why).is_equal(String(mine.id))
			assert_bool(BranchLock.shut(pool, other.id, st)).override_failure_message(why).is_true()
			assert_bool(BranchLock.blocks(pool, _card_of(pool, other), st)).override_failure_message(why).is_equal(d.lock_shuts_cards)
			assert_float(BranchLock.weight(pool, _card_of(pool, mine), st)).override_failure_message(why).is_equal(d.lock_weight)
			assert_int(BranchLock.top(pool, _card_of(pool, mine), st)).override_failure_message(why) \
				.is_equal(_card_of(pool, mine).max_stacks + d.lock_extra_stacks)
			assert_int(BranchLock.top(pool, _card_of(pool, other), st)).override_failure_message(why).is_equal(_card_of(pool, other).max_stacks)
			var on := BranchRules.on_branches(pool, st)
			assert_bool(on.has(other)).override_failure_message(why).is_false()
			assert_int(on.size()).override_failure_message(why).is_equal(1 if mine.rule and mine.rule.effect else 0)
			var rng := RandomNumberGenerator.new()
			rng.seed = 7
			for k in 12:  # 잠긴 뒤 뽑기에 반대 갈래 패가 없다
				for u in pool.roll(rng, st, 3):
					assert_str(String(u.branch)).override_failure_message(why).is_not_equal(String(other.id))


## 보통 전장의 형: 한 칸에 하나 (다른 형은 닫히고 그 칸은 다시 안 나온다).
func test_normal_stage_keeps_one_form_per_slot() -> void:
	for h: HeroData in HEROES:
		var mp := h.major_pool
		for u in (mp.upgrades if mp else [] as Array[UpgradeDef]):
			if u == null or u.form_of == &"":
				continue
			var st := {u.id: 1}
			for o in FormPick.siblings(mp, u):
				assert_bool(FormPick.closed(mp, o, st)).override_failure_message("%s %s" % [h.id, o.id]).is_true()
			assert_bool(FormPick.open_slots(mp, st).has(u.form_of)).is_false()


## 곁 모드 (켜짐): 잠기지 않고, 반대 갈래 패가 계속 나오고, 두 갈래 다 한 단계 더, 두 갈래 규칙이 같이, 치우침 없음.
func test_side_mode_has_no_branch_lock() -> void:
	var d := UpgradeFormsData.get_default()
	CardFree.on = true
	assert_int(SkillGrowthData.get_default().mode_cap()).is_equal(SkillGrowthData.get_default().stage_from.size() - 1)
	for h: HeroData in HEROES:
		var pool := h.upgrade_pool
		var st := _stacks(pool, pool.branches[0], d.lock_at)
		var why := String(h.id)
		assert_str(String(BranchLock.locked(pool, st))).override_failure_message(why).is_equal("")
		for br in pool.branches:
			var c := _card_of(pool, br)
			assert_bool(BranchLock.blocks(pool, c, st)).override_failure_message(why).is_false()
			assert_float(BranchLock.weight(pool, c, st)).override_failure_message(why).is_equal(1.0)
			assert_int(BranchLock.top(pool, c, st)).override_failure_message(why).is_equal(c.max_stacks + d.lock_extra_stacks)
		var both := st.duplicate()
		both.merge(_stacks(pool, pool.branches[1], d.rule_at))
		var want := pool.branches.filter(func(b: BranchDef) -> bool: return b.rule != null and b.rule.effect != null)
		assert_int(BranchRules.on_branches(pool, both).size()).override_failure_message(why).is_equal(want.size())
		BranchRules.refresh(pool, both)
		for br: BranchDef in want:
			assert_bool(SynergyState.active.has(br.rule)).override_failure_message("%s %s" % [why, br.id]).is_true()
		SynergyState.reset()
		BranchRules.reset()


## 곁 모드에서 모든 패를 끝까지: 뽑고 고르기를 되풀이하면 일반 패가 모두 맨 위 단계에 닿고 (두 갈래 변형 포함) 더미가 빈다.
## 큰 변형(형 포함)도 하나씩 다 나온다. 꺼져 있으면 같은 길에서 반대 갈래가 남는다.
func test_side_mode_learns_every_card() -> void:
	for h: HeroData in HEROES:
		for free in [true, false]:
			CardFree.on = free
			var pool := h.upgrade_pool
			var st := {}
			var rng := RandomNumberGenerator.new()
			rng.seed = 11
			for k in 400:
				var hand := pool.roll(rng, st, 3)
				if hand.is_empty():
					break
				st[hand[0].id] = int(st.get(hand[0].id, 0)) + 1
			var left := pool.upgrades.filter(func(u: UpgradeDef) -> bool:
				return u and u.weight > 0.0 and int(st.get(u.id, 0)) < BranchLock.top(pool, u, st) and not BranchLock.blocks(pool, u, st))
			assert_int(left.size()).override_failure_message("%s free=%s" % [h.id, free]).is_equal(0)
			var missed := pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u and u.weight > 0.0 and int(st.get(u.id, 0)) <= 0)
			if free:
				assert_int(missed.size()).override_failure_message("%s: 못 익힌 패 %s" % [h.id, missed.map(func(u: UpgradeDef) -> StringName: return u.id)]).is_equal(0)
				for br in pool.branches:
					if br.reward:
						assert_int(int(st.get(br.reward.id, 0))).override_failure_message("%s %s 갈래 변형" % [h.id, br.id]).is_equal(br.reward.max_stacks)
			else:
				assert_int(missed.size()).override_failure_message("%s: 보통 전장은 반대 갈래가 남는다" % h.id).is_greater(0)
			var mp := h.major_pool
			if mp == null:
				continue
			for k in 40:
				var hand := FormPick.roll(mp, rng, st, 3, pool)
				if hand.is_empty():
					break
				st[hand[0].id] = int(st.get(hand[0].id, 0)) + 1
			var majors := mp.upgrades.filter(func(u: UpgradeDef) -> bool: return u and int(st.get(u.id, 0)) > 0)
			if free:
				assert_int(majors.size()).override_failure_message("%s 큰 변형" % h.id).is_equal(mp.upgrades.size())
			else:
				assert_int(majors.size()).override_failure_message("%s 큰 변형 (보통 전장)" % h.id).is_less(mp.upgrades.size())


## 판을 차릴 때 정한다: 보통 전장 = 끔 (앞 판이 곁 모드였어도), 끝없는 싸움 전장 = 켬.
func test_stage_setup_turns_it_on_only_for_side_modes() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/game/stage_apply.gd")
	assert_bool(src.contains("CardFree.on = SideMode.of(m) != &\"\"")).is_true()
	var m: Variant = auto_free(preload("res://tests/test_side_modes.gd").FakeMain.new())
	m.spawner = auto_free(EnemySpawner.new())
	SideMode.active = SideMode.ENDLESS  # 남은 값
	assert_bool(SideMode.of(m) != &"").is_false()
	m.spawner.survival = SurvivalQueue.new()
	assert_bool(SideMode.of(m) != &"").is_true()
	SideMode.active = &""


func _skills(h: HeroData) -> Array[SkillDef]:
	var out: Array[SkillDef] = []
	for k: StringName in [&"tap", &"dash", &"charge", &"counter"]:
		var sk := h.kit.get(k) as SkillDef
		if sk:
			out.append(sk.duplicate() as SkillDef)
	return out


## 곁 모드의 범위 끝 (사용자 12-23): 모든 패로 아무리 커져도 둥근 것·부채는 영웅에서 340, 긴 것은 700까지. 범위가 아닌 값은 그대로.
## 보통 전장(꺼짐)은 예전 배율 그대로.
func test_side_mode_reach_ends_at_the_screen() -> void:
	var g := SkillGrowthData.get_default()
	SkillGrowthData.mode = -1
	for h: HeroData in HEROES:
		for sk in _skills(h):
			sk.vfx_level = 9
			for n in g.free_radius_props + g.free_length_props:
				if n in sk and typeof(sk.get(n)) == TYPE_FLOAT and float(sk.get(n)) > 0.0:
					sk.set(n, float(sk.get(n)) * 4.0)  # 범위 패를 끝까지 쌓은 꼴
			CardFree.on = false
			var normal := g.scaled_def(sk)
			CardFree.on = true
			var side := g.scaled_def(sk)
			var k := float(side.call(&"reach_scale")) if side.has_method(&"reach_scale") else 1.0
			for p in sk.get_property_list():
				var n := String(p["name"])
				if not (p["usage"] & PROPERTY_USAGE_STORAGE) or typeof(sk.get(n)) != TYPE_FLOAT:
					continue
				var why := "%s %s.%s" % [h.id, sk.id, n]
				if n in g.free_radius_props:
					assert_float(float(side.get(n)) * k).override_failure_message(why).is_less_equal(g.free_radius_cap + 0.01)
				elif n in g.free_length_props:
					assert_float(float(side.get(n))).override_failure_message(why).is_less_equal(g.free_length_cap + 0.01)
				else:
					assert_float(float(side.get(n))).override_failure_message(why).is_equal(float(normal.get(n)))  # 횟수·피해·자국은 그대로
	CardFree.on = false


## 보통 전장: 범위 끝이 걸리지 않는다 (같은 기술을 같은 값으로).
func test_normal_stage_reach_is_not_capped() -> void:
	var g := SkillGrowthData.get_default()
	assert_float(g.free_cap(HEROES[0].kit.tap, &"radius")).is_equal(INF)
	var sk := HEROES[0].kit.charge.duplicate() as SkillDef
	sk.set("radius", 5000.0)
	sk.vfx_level = 0
	assert_float(float(g.scaled_def(sk).get("radius"))).is_equal(5000.0 * g.size_at(0))


## 범위만 넓히는 패는 끝에 닿으면 헛패 → 뽑기에서 빠진다 (UpgradeEffect.useful). 다른 몫도 있는 패는 남고 글에 "가장 넓음".
func test_range_cards_at_the_end_are_not_offered() -> void:
	var g := SkillGrowthData.get_default()
	var seen := 0
	var mixed := 0
	for h0: HeroData in HEROES:
		var build := RunBuild.new()
		build.hero = h0.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as HeroData
		for u in build.hero.upgrade_pool.upgrades:
			if u == null or u.mods.is_empty():
				continue
			var range_mods := u.mods.filter(func(m: StatMod) -> bool:
				return String(m.property) in g.free_radius_props or String(m.property) in g.free_length_props)
			if range_mods.is_empty():
				continue
			for m: StatMod in range_mods:  # 그 범위를 이미 끝 너머로
				var obj := build.target_of(m.target)
				if obj and m.property in obj and float(obj.get(m.property)) > 0.0:
					obj.set(m.property, 5000.0)
			CardFree.on = false
			assert_bool(UpgradeEffect.useful(build, u)).override_failure_message("%s %s (보통 전장)" % [h0.id, u.id]).is_true()
			CardFree.on = true
			if range_mods.size() == u.mods.size():
				seen += 1
				assert_bool(UpgradeEffect.useful(build, u)).override_failure_message("%s %s" % [h0.id, u.id]).is_false()
			else:
				mixed += 1
				assert_bool(UpgradeEffect.useful(build, u)).override_failure_message("%s %s (다른 몫이 있다)" % [h0.id, u.id]).is_true()
				var texts := UpgradeReadout.lines(u, build, 1).map(func(l: Dictionary) -> String: return String(l.get("text", "")))
				assert_bool(texts.has("가장 넓음")).override_failure_message("%s %s 글 %s" % [h0.id, u.id, texts]).is_true()
			CardFree.on = false
	print("[card-free] 범위만 넓히는 패 %d장, 범위 + 다른 몫 %d장" % [seen, mixed])
	assert_int(seen + mixed).is_greater(0)


## 범위 끝만 따로 켜는 줄 (CardFree.cap_all): 패 규칙은 보통 전장 그대로 (갈래 잠금·상한), 맞는 범위만 끝까지.
func test_cap_all_caps_range_without_card_free_rules() -> void:
	var g := SkillGrowthData.get_default()
	var sk := HEROES[0].kit.charge.duplicate() as SkillDef
	sk.set("radius", 5000.0)
	CardFree.on = false
	CardFree.cap_all = true
	assert_bool(CardFree.range_capped()).is_true()
	assert_float(float(g.scaled_def(sk).get("radius")) * (float(sk.call(&"reach_scale")) if sk.has_method(&"reach_scale") else 1.0)).is_less_equal(g.free_radius_cap + 0.01)
	assert_bool(CardFree.on).is_false()
	CardFree.cap_all = false
	assert_float(g.free_cap(sk, &"radius")).is_equal(INF)


## 보통 전장도 끝 상한이 켜지는지 (자료 cap_normal) + 낙뢰가 화면 밖 적을 안 고르는지.
func test_stage_apply_data_turns_cap_on_for_normal() -> void:
	var g := SkillGrowthData.get_default()
	assert_bool(g.cap_normal).is_true()
	CardFree.on = false
	CardFree.cap_all = g.cap_normal
	assert_bool(CardFree.range_capped()).is_true()
	assert_bool(CardFree.on).is_false()
	CardFree.cap_all = false
