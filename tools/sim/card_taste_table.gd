extends SceneTree
## 봇이 패를 어떻게 고르나 (싸움 없음, 12-25): 기준 여덟 사람 × 영웅 넷 × 난이도, 게임과 같은 뽑기 (UpgradePool.roll → FillerCards.top_up → RunBuild.apply,
## 합친 고르기의 남는 칸은 고르기 하나로 돌려줌). 봇 16과 17을 같은 씨앗으로 견준다.
## Actions: gdunit.yml scripts=res://tools/sim/card_taste_table.gd, hh_env HH_BOT=v17persona0,HH_OR_RUNS=60 (HH_OR_MODE=0|1, HH_OR_HEROES=점으로)
## 나오는 줄: [taste-sum] 봇 영웅 난이도 사람 | 넓게 많이 속도 생존 % (고른 칸) | 완성한 기술 수 (판 평균) | 완성 셋 이상 %
##            [taste-card] 봇 영웅 난이도 패 | 뜬 횟수 고른 횟수 고른 % (여덟 사람 모두)

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
## 숨 고르기 여섯 × [1, 2] + 대장 앞 [1, 1, 1] + 정예 몫 넷 [1] = 22칸 (노트 셈: 21~22).
const GAINS: Array[int] = [1, 2, 1, 1, 2, 1, 1, 2, 1, 1, 2, 1, 1, 2, 1, 1, 1]


func _init() -> void:
	var runs := int(_env("HH_OR_RUNS", "60"))
	SkillGrowthData.top_open = true
	for mode in _env("HH_OR_MODE", "0.1").split(".", false):
		SkillGrowthData.mode = int(mode)
		for h in _env("HH_OR_HEROES", ".".join(HEROES)).split(".", false):
			for ver: int in [16, 17]:
				_hero(h, ver, runs)
	SkillGrowthData.mode = -1
	print("[taste-done]")
	quit()


func _env(k: String, d: String) -> String:
	var v := OS.get_environment(k)
	return v if v != "" else d


func _hero(hero_id: String, ver: int, runs: int) -> void:
	var seen := {}
	var took := {}
	var all := [0, 0, 0, 0, 0]
	for who: int in BotPersona.PANEL:
		var kinds := [0, 0, 0, 0, 0]
		var done := 0
		var many_done := 0
		for r in runs:
			var d := _run(hero_id, ver, who, r, kinds, seen, took)
			done += d
			many_done += 1 if d >= 3 else 0
		for k in 5:
			all[k] += kinds[k]
		_line(hero_id, ver, "p%d" % who, kinds, float(done) / runs, 100.0 * many_done / runs)
	_line(hero_id, ver, "모두", all, -1.0, -1.0)
	var ids := seen.keys()
	ids.sort()
	for id in ids:
		print("[taste-card] v%d %s m%d %s | %d %d %.0f%%" % [ver, hero_id, SkillGrowthData.mode, id, seen[id], int(took.get(id, 0)), 100.0 * int(took.get(id, 0)) / seen[id]])


func _line(hero_id: String, ver: int, who: String, k: Array, done: float, three: float) -> void:
	var n := maxi(k[0] + k[1] + k[2] + k[3] + k[4], 1)
	print("[taste-sum] v%d %s m%d %s | 넓게 %.0f 많이 %.0f 속도 %.0f 생존 %.0f | 완성 %.2f | 셋 이상 %.0f%%" % [ver, hero_id, SkillGrowthData.mode, who,
		100.0 * k[0] / n, 100.0 * k[1] / n, 100.0 * k[2] / n, 100.0 * (k[3] + k[4]) / n, done, three])


## 한 판: 고른 칸의 종류를 kinds에 더하고, 완성한 기술 수를 돌려준다.
func _run(hero_id: String, ver: int, who: int, seed_no: int, kinds: Array, seen: Dictionary, took: Dictionary) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5000 + seed_no
	BotRng.game_seed = 5000 + seed_no * 31 + who
	var hd := load("res://data/heroes/%s.tres" % hero_id) as HeroData
	var b := RunBuild.new()
	b.own = false
	b.hero = hd.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as HeroData
	var pool := b.hero.upgrade_pool
	var taste := BotCardTaste.sample(who)
	var old := String(BotPersona.sample(who)["cards"])
	var gains := GAINS.duplicate()
	var n := 0
	while n < gains.size():
		var gain: int = gains[n]
		var hand: Array[UpgradeDef] = pool.roll(rng, b.picked, 3, func(u: UpgradeDef) -> bool: return UpgradeEffect.useful(b, u) and not b.card_capped(u, 1))
		hand = FillerCards.top_up(hand, 3, rng)
		if hand.is_empty():
			break
		var i := BotCardTaste.choose(taste, who, hand, b, gain, func(k: int) -> float: return BotRng.f(&"card_taste", [n, k])) if ver >= 17 \
			else BotCardPick.choose(hand, old, n)
		var u := hand[i]
		if ver < 17:
			BotCardPick.note_branch(u, n)
		for h in hand:
			seen[h.id] = int(seen.get(h.id, 0)) + 1
		took[u.id] = int(took.get(u.id, 0)) + 1
		var top := BranchLock.top(pool, u, b.picked)
		var steps := 1 if u is FillerCard else clampi(top - int(b.picked.get(u.id, 0)), 1, gain)
		for s in steps:
			if u is FillerCard:
				b.picked[u.id] = int(b.picked.get(u.id, 0)) + 1
			else:
				b.apply(u)
			kinds[BotCardTaste.kind(u)] += 1
		if u.row != &"" and gain > steps:
			gains.append(gain - steps)  # 남는 칸은 고르기 하나로 (RunOffers)
		n += 1
	var done := 0
	for slot in BotCardTaste.SLOTS:
		done += 1 if SkillRows.done(b.hero.kit.get(slot) as SkillDef) else 0
	return done
