extends SceneTree
## 전장 한 판의 패 고르기를 싸움 없이 끝까지 센다 (12-27 사용자 "패가 부족한거 같던데 막판가니 풀벌레만 나오고 약초나오고").
## 물결 목록(WaveRunner)의 적 점수 → 경지(RunProgress) → 숨 고르기 계획(LevelRules.plan, 정예 몫, 대장 앞) → 손(RunOffers와 같은 길) → 적용.
## godot --headless -s res://tools/sim/offer_run.gd
## 판 둘: 보통 솜씨 (잘한 행동 점수를 물결 상한의 절반, 시작 패 0) · 잘하는 솜씨 (상한까지, 지난 판의 가르침 3장). 그리고 적장 사냥 (칸마다 경지 둘로 어림).
## 환경: HH_OF_RUNS=200 (전장마다 씨앗 수)

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const MODES := ["보통", "어려움", "지옥"]
const COUNT := 3

const RUNGS := 14

var act := 0.5
var start := 0


func _init() -> void:
	CardFree.cap_all = SkillGrowthData.get_default().cap_normal  # 게임(StageApply)과 같게
	var runs := _env("HH_OF_RUNS", 200.0)
	for row: Array in [["보통 솜씨", 0.5, 0], ["잘하는 솜씨", 1.0, 3]]:
		act = row[1]
		start = row[2]
		for policy: String in ["무작위", "모으기"]:
			print("[offer-run] | 판·손 | 영웅 | 난이도 | 끝 경지 | 고르기 | 약초 낀 손 | 약초 낀 판 | 첫 약초 손 | 기술 하나만 남은 손 | 손의 기술 패가 한 기술(2장↑) 앞 절반 | 뒤 절반 | 기본 두 장 손 | 기술 0·기본 셋↑ 남은 손 | 세 장 안 되는 손 | 첫·둘째·셋째 완성 (몇 번째 고르기, 닿은 판) | 한 판 완성 수 |")
			for h: String in HEROES:
				for mode in 3:
					_hero(h, mode, int(runs), policy, "%s·%s" % [row[0], policy])
	_hunts(int(runs))
	quit()


func _hero(id: String, mode: int, runs: int, policy: String, label: String) -> void:
	SkillGrowthData.mode = mode
	SynergyState.level = mode
	var hd := load("res://data/heroes/%s.tres" % id) as HeroData
	var t := {"n": 0, "level": 0, "picks": 0, "herb": 0, "herb_runs": 0, "first": 0, "one_left": 0, "same_a": 0, "same_b": 0, "two": 0, "basics": 0, "short": 0, "forms": 0, "done": [0, 0, 0], "done_at": [0, 0, 0]}
	var slots: Array = (load("res://data/campaigns/%s.tres" % id) as HeroCampaign).slots
	for step in slots.size():
		var st := load("res://data/stages/%s.tres" % slots[step].id) as StageTheme
		for r in runs:
			_run(hd, st, step, mode, 5000 + r, policy, t)
	var n := float(t.n)
	print("[offer-run] | %s | %s | %s | %.1f | %.1f | %.2f | %.0f%% | %s | %.2f | %.2f | %.2f | %.2f | %.2f | %.2f | %s | %.3f |" % [label, id, MODES[mode], t.level / n, t.picks / n,
		t.herb / n, 100.0 * t.herb_runs / n, "%.1f" % (float(t.first) / t.herb_runs) if t.herb_runs > 0 else "-", t.one_left / n,
		t.same_a / n, t.same_b / n, t.two / n, t.basics / n, t.short / n,
		" · ".join(range(3).map(func(k: int) -> String: return "%.2f (%.0f%%)" % [float(t.done_at[k]) / maxi(t.done[k], 1), 100.0 * t.done[k] / n])), t.forms / n])


func _run(hd: HeroData, st: StageTheme, step: int, mode: int, seed_value: int, policy: String, t: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var cfg := load("res://data/runs/default_run.tres") as RunConfig
	var p := RunProgress.new(cfg)
	var b := RunBuild.new()
	b.hero = hd.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as HeroData
	SynergyState.reset()
	var hands: Array[Dictionary] = []
	var at: Array[int] = []  # 첫째·둘째·셋째 완성이 몇 번째 고르기였나
	var ws := st.waves
	var runner := WaveRunner.new(ws)
	runner.smarts = SmartsLadder.get_default().smarts(mode, step)
	for i in start:
		_offer(b, p, rng, 1, policy, hands)
	for i in ws.waves.size():
		var elites := _fight(runner, i, p, st, mode, rng)
		var gains: Array[int] = cfg.levels.plan(p.pending, i == ws.waves.size() - 1)
		p.pending = maxi(p.pending - LevelRules.used(gains), 0)
		for k in elites:  # 큰 변형 더미가 비어 있으면 정예의 몫 = 한 단계짜리 고르기 (RunOffers.offer_next)
			gains.append(1)
		while not gains.is_empty():
			var g: int = gains.pop_front()
			var rest := _offer(b, p, rng, g, policy, hands)
			if rest > 0:
				gains.append(rest)
			_note_done(b, hands.size(), at)
	for slot: StringName in [&"tap", &"dash", &"charge", &"counter"]:
		t.forms += int(SkillRows.done(b.hero.kit.get(slot) as SkillDef))
	for k in at.size():
		t.done[k] += 1
		t.done_at[k] += at[k]
	t.n += 1
	t.level += p.level
	t.picks += hands.size()
	var first := -1
	for i in hands.size():
		var h := hands[i]
		if h.herb:
			t.herb += 1
			if first < 0:
				first = i + 1
		for k: String in ["one_left", "two", "basics", "short"]:
			t[k] += int(h[k])
		if h.same:
			t["same_a" if i * 2 < hands.size() else "same_b"] += 1
	if first > 0:
		t.herb_runs += 1
		t.first += first


## 적장 사냥: 시작 패 + 칸마다 (rung_cards + 경지 둘)장 + 큰 변형 몫 하나. 빈 손이면 창 없이 이어 간다 (RunOffers).
func _hunts(runs: int) -> void:
	CardFree.on = true
	var d := load(FoeHunt.PATH) as FoeHuntData
	print("[offer-run] | 적장 사냥 | 고르기 (%d칸) | 약초 낀 손 | 첫 약초 손 | 첫 약초 칸 | 손의 기술 패가 한 기술(2장↑) | 기본 두 장 손 | 세 장 안 되는 손 |" % RUNGS)
	for id: String in HEROES:
		var hd := load("res://data/heroes/%s.tres" % id) as HeroData
		var rules := FoeHuntRun.levels_for((load("res://data/runs/default_run.tres") as RunConfig).levels, d)
		var s := {"picks": 0, "herb": 0, "first": 0, "rung": 0, "same": 0, "two": 0, "short": 0}
		for r in runs:
			var rng := RandomNumberGenerator.new()
			rng.seed = 5000 + r
			var p := RunProgress.new(null)
			var b := RunBuild.new()
			b.hero = hd.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as HeroData
			SynergyState.reset()
			var hands: Array[Dictionary] = []
			var rung_of: Array[int] = []
			for i in RUNGS + 1:
				var gains: Array[int] = []
				for k in d.start_picks if i == 0 else 0:
					gains.append(1)
				if i > 0:
					gains = rules.plan(d.rung_cards + 2, true)
					gains.append(1)
				while not gains.is_empty():
					var rest := _offer(b, p, rng, gains.pop_front(), "무작위", hands)
					if rest > 0:
						gains.append(rest)
				while rung_of.size() < hands.size():
					rung_of.append(i)
			s.picks += hands.size()
			var seen := false
			for k in hands.size():
				s.herb += int(hands[k].herb)
				s.same += int(hands[k].same)
				s.two += int(hands[k].two)
				s.short += int(hands[k].short)
				if hands[k].herb and not seen:
					seen = true
					s.first += k + 1
					s.rung += rung_of[k]
		var n := float(runs)
		print("[offer-run] | %s | %.1f | %.2f | %s | %s | %.2f | %.2f | %.2f |" % [id, s.picks / n, s.herb / n, "%.1f" % (s.first / n) if s.herb > 0 else "-", "%.1f" % (s.rung / n) if s.herb > 0 else "-", s.same / n, s.two / n, s.short / n])
	CardFree.on = false


static func _note_done(b: RunBuild, pick: int, at: Array[int]) -> void:
	var n := 0
	for slot: StringName in [&"tap", &"dash", &"charge", &"counter"]:
		n += int(SkillRows.done(b.hero.kit.get(slot) as SkillDef))
	while at.size() < mini(n, 3):
		at.append(pick)


## 물결 하나의 점수. 반환: 잡은 정예 수.
func _fight(runner: WaveRunner, i: int, p: RunProgress, st: StageTheme, mode: int, rng: RandomNumberGenerator) -> int:
	runner._start(i)
	var mult := runner.data.xp_mult
	var k := p.config.score.kill_mult
	var elites := 0
	for q in runner._queue:
		if q is FormationData:
			p.add_xp(floori((q as FormationData).member.xp * (q as FormationData).count * (q as FormationData).xp_mult * mult * k))
			continue
		var group: Array = [q]
		if q == null:
			group = runner.elite_group() if not runner.elite_group().is_empty() else [st.elite]
		for d: EnemyData in group:
			if d:
				p.add_xp(roundi(d.xp * mult * k))
				elites += int(d.is_elite)
	if runner.data.guests:
		for r: StageGuestRow in runner.data.guests.rows:
			if r and r.enemy and r.slot == StageGuestRow.Slot.ELITE and r.wave == i + 1 and rng.randf() < r.chance_for(mode):
				p.add_xp(roundi(r.enemy.xp * mult * k))
				elites += int(r.enemy.is_elite)
	var s := p.config.score
	p.add_xp(roundi((s.combo_finish + s.evade + s.counter_hit + s.full_charge) * s.per_wave_cap * act))
	return elites


## 고르기 한 번 (RunOffers.offer_next → on_upgrade_chosen). 반환: 줄이 먼저 차서 돌려받는 단계 수.
func _offer(b: RunBuild, p: RunProgress, rng: RandomNumberGenerator, gain: int, policy: String, hands: Array[Dictionary]) -> int:
	var pool := b.hero.upgrade_pool
	var open := {}  # 아직 자리가 있는 기술
	var basics := 0
	for u in pool.upgrades:
		if u and u.weight > 0.0 and int(p.stacks.get(u.id, 0)) < BranchLock.top(pool, u, p.stacks) and UpgradeEffect.useful(b, u) and not b.card_capped(u, 1):
			if UpgradePool.is_basic(u):
				basics += 1
			else:
				open[u.mods[0].target] = true
	var hand := pool.roll(rng, p.stacks, COUNT, func(u: UpgradeDef) -> bool: return UpgradeEffect.useful(b, u) and not b.card_capped(u, 1))
	if hand.is_empty() and CardFree.on:
		return 0
	if not CardFree.on:  # 적장 사냥은 채우지 않는다
		hand = FillerCards.top_up(hand, COUNT, rng)
	if FormSides.mix(b, hand) == &"":
		PairCards.mix(b, p.stacks, hand, rng, CardFree.on)
	var seen: Array = hand.filter(func(u: UpgradeDef) -> bool: return u.row != &"").map(func(u: UpgradeDef) -> StringName: return u.mods[0].target)
	hands.append({"herb": hand.any(func(u: UpgradeDef) -> bool: return u is FillerCard), "one_left": open.size() == 1,
		"same": seen.size() >= 2 and seen.count(seen[0]) == seen.size(), "short": hand.size() < COUNT,
		"two": hand.filter(func(u: UpgradeDef) -> bool: return UpgradePool.is_basic(u)).size() >= 2, "basics": open.is_empty() and basics >= 3})
	var u := _choose(hand, p.stacks, pool, rng, policy)
	if u == null:
		return 0
	var held := int(p.stacks.get(u.id, 0))
	var top := BranchLock.top(pool, u, p.stacks)
	for i in maxi(mini(gain, top - held), 1):
		if i > 0 and b.card_capped(u, 1):
			break
		b.apply(u)
		p.stacks[u.id] = int(p.stacks.get(u.id, 0)) + 1
	return gain - (int(p.stacks[u.id]) - held) if u.row != &"" else 0


## 변형·짝패가 있으면 그것부터. 모으기 = 가장 많이 모은 기술, 없으면 기본 패. 약초는 다른 것이 없을 때만.
func _choose(hand: Array[UpgradeDef], stacks: Dictionary, pool: UpgradePool, rng: RandomNumberGenerator, policy: String) -> UpgradeDef:
	var big := hand.filter(func(u: UpgradeDef) -> bool: return u.side != &"" or not u.pair.is_empty())
	if not big.is_empty():
		return big[rng.randi_range(0, big.size() - 1)]
	var real := hand.filter(func(u: UpgradeDef) -> bool: return not (u is FillerCard))
	if real.is_empty():
		return hand[0] if not hand.is_empty() else null
	if policy == "모으기":
		var best: UpgradeDef = null
		var top := -1
		for u: UpgradeDef in real:
			var n := 0
			for o in pool.upgrades:
				if u.row != &"" and o and o.row != &"" and o.mods[0].target == u.mods[0].target:
					n += int(stacks.get(o.id, 0)) + 1
			if n > top:
				top = n
				best = u
		return best
	return real[rng.randi_range(0, real.size() - 1)]


func _env(k: String, d: float) -> float:
	var v := OS.get_environment(k)
	return float(v) if v != "" else d
