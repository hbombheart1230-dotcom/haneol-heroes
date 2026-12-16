extends SceneTree
## 강화 패 뽑기만 씨앗 고정으로 돌려 본다 (싸움 없음, 12-16 패 더미 점검). 게임과 같은 길:
## UpgradePool.roll(useful·card_capped 거름) → FillerCards.top_up → RunBuild.apply. 큰 변형(정예)은 빼고 일반 패만.
## godot --headless --script res://tools/sim/offer_roll.gd
## 환경: HH_OR_HEROES=gwanggaeto,shin_saimdang  HH_OR_RUNS=200  HH_OR_MODE=0(보통)
##       HH_OR_GAINS=1,2,…(고르기마다 단계 수, 숨 고르기 3장 = 2번 고르기 [1,2], 마지막 숨 [1,1,1])  HH_OR_ELITE=4,8,11 (그 고르기 앞에 정예 큰 변형)
##       HH_OR_POLICY=random|branch (branch = HH_OR_BRANCH 갈래 패가 손에 있으면 그것, 없으면 무작위)

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
## 빠르기 패: 이 속성을 줄이거나 늘리는 패 (기본 공격 간격·충전·쿨타임·이동).
const SPEED := [&"melee_interval", &"ranged_interval", &"dash_recharge_time", &"full_charge_time", &"cooldown", &"move_speed",
	&"cast_interval", &"fire_interval", &"spawn_interval"]


func _init() -> void:
	var heroes := _env("HH_OR_HEROES", ",".join(HEROES)).split(",", false)
	var runs := int(_env("HH_OR_RUNS", "200"))
	var gains: Array[int] = []
	for g in _env("HH_OR_GAINS", "1,2,1,2,1,2,1,2,1,2,1,1,1").split(",", false):
		gains.append(int(g))
	var elites: Array[int] = []
	for e in _env("HH_OR_ELITE", "4,8,11").split(",", false):
		elites.append(int(e))
	var policy := _env("HH_OR_POLICY", "random")
	SkillGrowthData.mode = int(_env("HH_OR_MODE", "0"))
	if _env("HH_OR_EXTRA", "") != "":  # 잠긴 갈래 덧 단계 비교 (0 = 12-16 전)
		UpgradeFormsData.get_default().lock_extra_stacks = int(_env("HH_OR_EXTRA", "1"))
	for h in heroes:
		_hero(h, runs, gains, elites, policy, StringName(_env("HH_OR_BRANCH", "")))
	quit()


func _hero(hero_id: String, runs: int, gains: Array[int], elites: Array[int], policy: String, want: StringName) -> void:
	var hd := load("res://data/heroes/%s.tres" % hero_id) as HeroData
	var picks := gains.size()
	var freq := {}  # id → [전체, 앞 1/3, 가운데, 뒤]
	var leak := 0
	var locked_hands := 0
	var lock_at_pick := 0.0
	var locked_runs := 0
	var speed := [0, 0, 0]  # 단계별 빠르기 패 자리 수
	var slots := [0, 0, 0]
	var elite_hands := 0
	var elite_locked := 0
	var elite_other := 0  # 잠긴 뒤 정예 큰 변형 손에 든 반대 갈래 기술 패
	var third := maxi(ceili(picks / 3.0), 1)
	var per_skill: Array[int] = []  # 고르기 차례마다 기술 패(갈래 패) 자리 수
	var why := {"max": [], "lock": [], "useless": [], "capped": []}  # 차례마다 빠진 갈래 패 수 (이유별)
	for i in picks:
		per_skill.append(0)
		for k in why:
			why[k].append(0)
	for r in runs:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5000 + r
		var b := RunBuild.new()
		b.hero = hd.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as HeroData
		SynergyState.reset()
		var pool := b.hero.upgrade_pool
		var first_lock := -1
		for i in picks:
			if elites.has(i) and b.hero.major_pool:
				var majors := FormPick.roll(b.hero.major_pool, rng, b.picked, 3, pool)
				var l0 := BranchLock.locked(pool, b.picked)
				if not majors.is_empty():
					elite_hands += 1
					if l0 != &"":
						elite_locked += 1
						for u in majors:
							var br := slot_branch(pool, u)
							if br != &"" and br != l0:
								elite_other += 1
					var mp := majors[rng.randi_range(0, majors.size() - 1)]
					b.apply(mp)
			for u in pool.upgrades:
				if u == null or u.branch == &"":
					continue
				if int(b.picked.get(u.id, 0)) >= BranchLock.top(pool, u, b.picked):
					why["max"][i] += 1
				elif BranchLock.blocks(pool, u, b.picked):
					why["lock"][i] += 1
				elif not UpgradeEffect.useful(b, u):
					why["useless"][i] += 1
				elif b.card_capped(u, 1):
					why["capped"][i] += 1
			var hand := pool.roll(rng, b.picked, 3, func(u: UpgradeDef) -> bool:
				return UpgradeEffect.useful(b, u) and not b.card_capped(u, 1))
			hand = FillerCards.top_up(hand, 3, rng)
			var lock := BranchLock.locked(pool, b.picked)
			if lock != &"":
				locked_hands += 1
				if first_lock < 0:
					first_lock = i
			var ph := mini(i / third, 2)
			for u in hand:
				var row: Array = freq.get(u.id, [0, 0, 0, 0])
				row[0] += 1
				row[1 + ph] += 1
				freq[u.id] = row
				slots[ph] += 1
				if is_speed(u):
					speed[ph] += 1
				if u.branch != &"" and not (u is FillerCard):
					per_skill[i] += 1
				if lock != &"" and u.branch != &"" and u.branch != lock and not (u is FillerCard):
					leak += 1
			var pick := _choose(hand, rng, policy, want)
			if pick == null:
				continue
			if pick is FillerCard:
				b.picked[pick.id] = int(b.picked.get(pick.id, 0)) + 1
				continue
			b.apply(pick)
			for k in mini(gains[i], BranchLock.top(pool, pick, b.picked) - int(b.picked.get(pick.id, 0)) + 1) - 1:  # RunOffers.on_upgrade_chosen 같은 합친 단계
				if b.card_capped(pick, 1):
					break
				b.apply(pick)
		if first_lock >= 0:
			locked_runs += 1
			lock_at_pick += first_lock + 1
	var hands := runs * picks
	print("\n## %s  runs=%d picks=%d gains=%s policy=%s branch=%s mode=%d" % [hero_id, runs, picks, gains, policy, want, SkillGrowthData.mode])
	print("hands=%d  locked hands=%d  locked runs=%d (avg first locked pick %.1f)  other-branch normal cards in locked hands=%d" % [
		hands, locked_hands, locked_runs, lock_at_pick / maxf(locked_runs, 1), leak])
	print("elite hands=%d  after lock=%d  other-branch big cards in those=%d" % [elite_hands, elite_locked, elite_other])
	print("speed share of hand slots: early %.0f%%  mid %.0f%%  late %.0f%%" % [
		100.0 * speed[0] / maxi(slots[0], 1), 100.0 * speed[1] / maxi(slots[1], 1), 100.0 * speed[2] / maxi(slots[2], 1)])
	var line := "skill-card share by pick:"
	for i in picks:
		line += " %d:%.0f%%" % [i + 1, 100.0 * per_skill[i] / (runs * 3.0)]
	print(line)
	for k in why:
		var w := "  skill cards out (avg per run) by %s:" % k
		for i in picks:
			w += " %.1f" % (float(why[k][i]) / runs)
		print(w)
	var ids := freq.keys()
	ids.sort_custom(func(a, c) -> bool: return freq[a][0] > freq[c][0])
	print("| card | branch | speed | seen % of hands | early | mid | late |")
	for id in ids:
		var u := _find(pool_of(hd), id)
		var row: Array = freq[id]
		print("| %s | %s | %s | %.1f | %d | %d | %d |" % [id, u.branch if u else "-", "y" if u and is_speed(u) else "", 100.0 * row[0] / hands, row[1], row[2], row[3]])


static func is_speed(u: UpgradeDef) -> bool:
	for m in u.mods:
		if SPEED.has(m.property):
			return true
	return false


## 큰 변형이 건드리는 기술 칸의 갈래 (그 칸을 건드리는 일반 패의 갈래).
static func slot_branch(pool: UpgradePool, major: UpgradeDef) -> StringName:
	if major.branch != &"":
		return major.branch
	for m in major.mods:
		for u in pool.upgrades:
			if u and u.branch != &"":
				for n in u.mods:
					if n.target == m.target and m.target in [&"tap", &"dash", &"charge", &"counter"]:
						return u.branch
	return &""


func pool_of(hd: HeroData) -> UpgradePool:
	return hd.upgrade_pool


func _find(pool: UpgradePool, id: StringName) -> UpgradeDef:
	for u in pool.upgrades:
		if u and u.id == id:
			return u
	return null


func _choose(hand: Array[UpgradeDef], rng: RandomNumberGenerator, policy: String, want: StringName) -> UpgradeDef:
	if hand.is_empty():
		return null
	if policy == "branch":
		for u in hand:
			if u.branch == want and not (u is FillerCard):
				return u
	return hand[rng.randi_range(0, hand.size() - 1)]


func _env(k: String, d: String) -> String:
	var v := OS.get_environment(k)
	return v if v != "" else d
