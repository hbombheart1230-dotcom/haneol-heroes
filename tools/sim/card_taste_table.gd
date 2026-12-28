extends SceneTree
## 봇이 패를 어떻게 고르나 (싸움 없음, 12-25): 기준 여덟 사람 × 영웅 넷 × 난이도, 게임과 같은 뽑기 (UpgradePool.roll → FillerCards.top_up → RunBuild.apply,
## 합친 고르기의 남는 칸은 고르기 하나로 돌려줌). 봇 16과 17을 같은 씨앗으로 견준다.
## Actions: gdunit.yml scripts=res://tools/sim/card_taste_table.gd, hh_env HH_BOT=v17persona0,HH_OR_RUNS=60 (HH_OR_MODE=0|1, HH_OR_HEROES=점으로)
## 나오는 줄: [taste-sum] 봇 영웅 난이도 사람 | 넓게 많이 속도 생존 % (고른 칸) | 완성한 기술 수 (판 평균) | 완성 셋 이상 %
##            [taste-card] 봇 영웅 난이도 패 | 뜬 횟수 고른 횟수 고른 % (여덟 사람 모두)

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
## 물결이 끝날 때마다의 고르기 (진짜 판의 기록에 맞춤, 12-25 런 여섯 144판: 셋째 물결 들어갈 때 고르기 4~5번, 넷째 9~10, 다섯째 13~14, 대장 앞 18~21).
## 셋째 물결 끝에는 정예 몫 하나, 넷째 끝에 셋 (12-28 중장이 넷째로). 모두 22칸.
const BY_WAVE: Array = [[1, 2], [1, 2], [1, 2, 1], [1, 2, 1, 1, 1], [1, 2], [1, 1, 1]]
## 모으던 기술 덤 (31): HH_OR_PULL=<배율x10>_<몇 점부터>를 점으로 (예: 10_2.20_2.30_2). 비면 자료 그대로.
var _tag := ""
var _when := [0.0, 0, 0.0, 0]  # 첫 완성의 물결 합·수, 둘째 완성의 물결 합·수
var _hands := [0, 0, 0, 0]  # 손 수, 아직 안 모은 기술이 있는 손, 공통 패가 있는 손, 새 기술이 남은 손


func _init() -> void:
	var runs := int(_env("HH_OR_RUNS", "60"))
	SkillGrowthData.top_open = true
	var g := SkillGrowthData.get_default()
	for pull in _env("HH_OR_PULL", "자료").split(".", false):
		if pull != "자료":
			var k := float(pull.get_slice("_", 0)) / 10.0
			g.row_pull_by_mode = PackedFloat32Array([k, k, k])
			g.row_pull_from = int(pull.get_slice("_", 1))
			g.row_pull_top = pull.get_slice_count("_") > 2  # 예: 50_2_top
		_tag = pull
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
	_when = [0.0, 0, 0.0, 0]
	_hands = [0, 0, 0, 0]
	var some := [0, 0]  # 하나라도 완성한 판, 둘 넘게 완성한 판
	var sum := 0
	var skills := 0
	for who: int in BotPersona.PANEL:
		var kinds := [0, 0, 0, 0, 0]
		var done := 0
		var many_done := 0
		for r in runs:
			var d := _run(hero_id, ver, who, r, kinds, seen, took)
			done += d
			many_done += 1 if d >= 3 else 0
			some[0] += 1 if d >= 1 else 0
			some[1] += 1 if d >= 2 else 0
			sum += d
			skills += _touched
		for k in 5:
			all[k] += kinds[k]
		_line(hero_id, ver, "p%d" % who, kinds, float(done) / runs, 100.0 * many_done / runs)
	_line(hero_id, ver, "모두", all, -1.0, -1.0)
	var n_run := float(runs * BotPersona.PANEL.size())
	print("[pity] 덤 %s v%d %s m%d | 완성 %.2f | 하나 이상 %.0f%% 둘 이상 %.0f%% | 첫 완성 물결 %.1f 둘째 %.1f | 손댄 기술 %.2f | 새 기술이 보인 손 %.0f%% 공통 패 %.0f%%" % [_tag, ver, hero_id, SkillGrowthData.mode,
		sum / n_run, 100.0 * some[0] / n_run, 100.0 * some[1] / n_run, _when[0] / maxf(_when[1], 1.0), _when[2] / maxf(_when[3], 1.0), skills / n_run,
		100.0 * _hands[1] / maxf(_hands[3], 1.0), 100.0 * _hands[2] / maxf(_hands[0], 1.0)])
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
	var gains: Array[int] = []
	var wave: Array[int] = []
	for w in BY_WAVE.size():
		for x: int in BY_WAVE[w]:
			gains.append(x)
			wave.append(w + 1)
	var had := 0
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
		_note_hand(b, hand)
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
			gains.insert(n + 1, gain - steps)  # 남는 칸은 바로 고르기 하나로 (RunOffers)
			wave.insert(n + 1, wave[n])
		var now := _done(b)
		for k in range(had, now):
			if k < 2:
				_when[k * 2] += wave[n]
				_when[k * 2 + 1] += 1
		had = now
		n += 1
	_touched = 0
	for slot in BotCardTaste.SLOTS:
		_touched += 1 if _filled(b, slot) > 0 else 0
	return _done(b)


var _touched := 0


func _done(b: RunBuild) -> int:
	var done := 0
	for slot in BotCardTaste.SLOTS:
		done += 1 if SkillRows.done(b.hero.kit.get(slot) as SkillDef) else 0
	return done


func _filled(b: RunBuild, slot: StringName) -> int:
	var sk := b.hero.kit.get(slot) as SkillDef
	return SkillRows.count(sk, &"wide") + SkillRows.count(sk, &"many")


## 손에 새 기술(아직 한 점도 없는 기술)과 공통 패가 계속 보이는지.
func _note_hand(b: RunBuild, hand: Array[UpgradeDef]) -> void:
	_hands[0] += 1
	if BotCardTaste.SLOTS.any(func(s: StringName) -> bool: return _filled(b, s) == 0):
		_hands[3] += 1
		if hand.any(func(u: UpgradeDef) -> bool: return u.row != &"" and _filled(b, BotCardTaste.slot_of(u)) == 0):
			_hands[1] += 1
	if hand.any(func(u: UpgradeDef) -> bool: return u.row == &""):
		_hands[2] += 1
