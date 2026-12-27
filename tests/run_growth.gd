class_name RunGrowth
extends RefCounted
## 시뮬레이션 한 판의 성장 (tests/run_sim.gd): main.gd·RunLevels와 같은 길로
##  - 점수: ScoreFeed (처치 = 적 xp × 무대 xp_mult × 점수표, 연타·회피·반격·기술 점수도 같은 신호로)
##  - 레벨업: LevelRules.grants_stats면 영웅 level_up 성장, 모든 기술 모습 단계 = vfx_bonus (#95 판정 크기도 따라감)
##  - 숨 고르기(물결 끝·보스 단계): LevelRules.plan대로 고르기, 정예를 잡았으면 큰 변형 먼저
##  - 패 고르기 규칙 (고정): 게임과 같은 가중치 뽑기(UpgradePool.roll, 씨앗 고정)로 3장을 펼치고 늘 첫 장.

const RUN_PATH := "res://data/runs/default_run.tres"

var progress: RunProgress
var build: RunBuild
var feed: ScoreFeed
var rng := RandomNumberGenerator.new()
var spawner: EnemySpawner
var major_pending: int = 0
var picks: Array[String] = []
var count: int = 3
## 부족함 재기 (12-24 메인 v3·v4): HH_PICK=conc 한 기술로 모음 (기본 = 늘 첫 장), HH_VFX_EVERY0=1 경지로 저절로 오름 끔,
## HH_V3=1 = 저절로 오름 끔 + 단계는 그 기술 패 1·3·5·7장 = 1·2·3·4단계 (자료 덮어쓰기 흉내).
var slot_cards := {&"tap": 0, &"dash": 0, &"charge": 0, &"counter": 0}  ## 기술마다 고른 패 수 (큰 변형 포함, 이 재기가 센다)
var ordinary_picks := 0  ## 고르기 횟수 (한 번에 여러 단계 합친 것도 한 번)
var merged_steps := 0  ## 합쳐서 오른 단계 수 합
var first3_wave := -1  ## 어느 기술이든 3단계에 처음 닿은 숨 고르기 차례 (1부터)
var _breaks := 0
const V3_RAW := [0, 1, 1, 3, 3, 6, 6, 9, 9, 9, 9, 9, 9, 9, 9, 9]


func begin(player: Player, caster: SkillCaster, atk: AutoAttack, sp: EnemySpawner, seed_value: int, clock: Callable) -> void:
	var cfg := ResourceLoader.load(RUN_PATH, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as RunConfig
	count = cfg.choice_count
	progress = RunProgress.new(cfg)
	if OS.get_environment("HH_VFX_EVERY0") == "1" or OS.get_environment("HH_V3") == "1":
		progress.rules().vfx_every = 0
	SkillGrowthData.top_open = false  # 앞 판이 경지 15에서 연 맨 위 단계가 남지 않게 (게임은 GrowthApply가 판마다)
	build = RunBuild.new()
	build.begin(player, caster, atk)
	feed = ScoreFeed.new(progress, cfg.score)
	feed.clock = clock
	feed.active = func() -> bool: return true
	feed.connect_to(player, caster)
	rng.seed = seed_value
	spawner = sp
	progress.leveled_up.connect(_on_level_up)
	sp.breather.connect(_on_breather)
	sp.child_entered_tree.connect(func(n: Node) -> void:
		if n is Enemy:
			(n as Enemy).killed.connect(_on_kill))


## 판 정리 (RunSim.free_all): 점수 시계는 시뮬(RunSim)을 붙든 람다라 RunSim → growth → feed → clock → RunSim 고리가 된다.
## 끊지 않으면 RefCounted 고리라 판마다 무대·영웅 사본(~1.3GB)이 프로세스 끝까지 남는다 (A8 2026-11-30 메모리 바닥).
func end() -> void:
	if feed:
		feed.clock = Callable()
		feed.active = Callable()


func _on_kill(e: Enemy) -> void:
	if e.data == null:
		return
	feed.kill(e, spawner.xp_mult())
	if e.data.is_elite and not BossNoCards.living_boss(spawner):  # 대장 싸움 중 정예는 패가 아니라 작은 보상 (게임과 같게)
		major_pending += 1


func _on_level_up(level: int) -> void:
	var r := progress.rules()
	if r == null or build.hero == null:
		return
	if r.grants_stats(level) and build.hero.level_up:
		build.apply(build.hero.level_up)
	build.set_level_vfx(r.vfx_bonus(level))
	if r.top_stage_level > 0 and level >= r.top_stage_level:
		SkillGrowthData.top_open = true  # 게임(RunLevels)과 같게
	RunLevels._heal(build.player, r.level_heal)  # 경지 오름 회복도 게임과 같게


## 숨 고르기: 큰 변형(정예) 먼저, 그다음 계획된 고르기마다 단계 수만큼.
func _on_breather(_slow: bool) -> void:
	var last := spawner.waves != null and spawner.waves.phase == WaveRunner.Phase.BOSS_WAIT
	feed.new_wave()
	var guard := build.player.get_node_or_null(PlayerGuard.NODE_NAME) as PlayerGuard if build.player else null
	if guard:
		guard.refill()  # 막기: 숨 고르기마다 (RunLevels.plan_break와 같게)
	if BossNoCards.living_boss(spawner):  # 대장 싸움 중엔 고르지 않는다 (BossNoCards)
		progress.pending = 0
		return
	var r := progress.rules()
	var gains: Array[int] = r.plan(progress.pending, last) if r else [1]
	progress.pending = maxi(progress.pending - LevelRules.used(gains), 0)
	while major_pending > 0:
		major_pending -= 1
		var majors := FormPick.roll(build.hero.major_pool, rng, progress.stacks, count, build.hero.upgrade_pool) if build.hero.major_pool else []  # 게임과 같게 (형)
		if majors.is_empty():
			major_pending = 0
			break
		var m: UpgradeDef = majors[0]  # 형 순서는 FormPick.roll이 굴린다 (게임·자동 조작과 같게 첫 장)
		build.apply(m)
		_after(m)
		progress.stacks[m.id] = int(progress.stacks.get(m.id, 0)) + 1
		picks.append("*" + String(m.id))
	for g in gains:
		var pool := build.hero.upgrade_pool
		var choices: Array[UpgradeDef] = pool.roll(rng, progress.stacks, count, func(x: UpgradeDef) -> bool: return UpgradeEffect.useful(build, x) and not build.card_capped(x, 1)) if pool else []  # main과 같게 (난이도 맨 위 단계 넘는 패 빼기)
		choices = FillerCards.top_up(choices, count, rng) if pool else choices  # main과 같게 (모자라면 기본 보상 패, 12-15 '나')
		if choices.is_empty():
			break
		var u: UpgradeDef = _choose(choices)
		var top := BranchLock.top(build.hero.upgrade_pool, u, progress.stacks)  # main과 같게 (고르기 전 값)
		build.apply(u)
		ordinary_picks += 1
		_after(u)
		if u is FillerCard:
			(u as FillerCard).use(build.player)  # main과 같게 (판 안에서 바로)
		progress.stacks[u.id] = int(progress.stacks.get(u.id, 0)) + 1
		for i in mini(g, top - int(progress.stacks.get(u.id, 0)) + 1) - 1:  # 한 번에 여러 단계 (main과 같은 식)
			if build.card_capped(u, 1):  # 난이도 맨 위 단계 문턱 앞에서 멈춤 (main과 같게)
				break
			build.apply(u)
			merged_steps += 1
			_after(u)
			progress.stacks[u.id] = int(progress.stacks.get(u.id, 0)) + 1
		_take_forms()
		picks.append("%s×%d<%s>" % [u.id, g, "/".join(choices.map(func(x: UpgradeDef) -> String: return String(x.id)))])  # 고른 것<제시된 것> (늘 첫 장, 12-20)
	_breaks += 1
	if first3_wave < 0 and stage_counts()[1] > 0:
		first3_wave = _breaks


## 다 찬 기술의 변형 손 (게임과 같게 고르기 몫 없이 바로). 고르는 규칙은 평소 패와 같다.
func _take_forms() -> void:
	while FormSides.owed(build) != &"":
		var hand: Array[UpgradeDef] = []
		FormSides.mix(build, hand)
		var u := _choose(hand)
		build.apply(u)
		_after(u)
		progress.stacks[u.id] = int(progress.stacks.get(u.id, 0)) + 1
		picks.append("*" + String(u.id))


## 패가 건드린 기술 (칸 이름 목록).
func slots_of(u: UpgradeDef) -> Array:
	var out: Array = []
	for m in u.mods:
		if slot_cards.has(m.target) and not out.has(m.target):
			out.append(m.target)
	return out


func _choose(choices: Array[UpgradeDef]) -> UpgradeDef:
	if OS.get_environment("HH_PICK") != "conc":
		return choices[0]
	var best := choices[0]
	var bs := -1
	for c in choices:
		var sc := 0
		for sl in slots_of(c):
			sc = maxi(sc, int(slot_cards[sl]))
		if c is FillerCard:
			sc = -1
		if sc > bs:
			bs = sc
			best = c
	return best


func _after(u: UpgradeDef) -> void:
	for sl in slots_of(u):
		slot_cards[sl] = int(slot_cards[sl]) + 1
		if OS.get_environment("HH_V3") == "1":
			var sk := build.hero.kit.get(sl) as SkillDef
			build._set_raw(sk, V3_RAW[mini(int(slot_cards[sl]), V3_RAW.size() - 1)])


## [끝 모습 단계(이번 난이도 맨 위 이상) 기술 수, 3단계 이상 기술 수] — 지금 기술 단계 기준.
func stage_counts() -> Array:
	var top := 0
	var three := 0
	var g := SkillGrowthData.get_default()
	for sl in slot_cards:
		var sk := build.hero.kit.get(sl) as SkillDef
		if sk == null:
			continue
		var st := g.stage_of(sk.vfx_level)
		top += 1 if st >= 3 + (1 if SkillGrowthData.mode != 0 else 0) else 0
		three += 1 if st >= 3 else 0
	return [top, three]


## 한 줄 요약 (재기용): 고르기 횟수·합침 단계·기술별 (패 수/단계)·맨 위 기술 수·3단계 첫 숨.
func summary() -> Dictionary:
	var g := SkillGrowthData.get_default()
	var per := []
	for sl in slot_cards:
		var sk := build.hero.kit.get(sl) as SkillDef
		per.append("%s %d/%d" % [sl, int(slot_cards[sl]), g.stage_of(sk.vfx_level) if sk else -1])
	return {"picks": ordinary_picks, "merged": merged_steps, "per": " ".join(per), "top": stage_counts()[0], "three": stage_counts()[1], "first3": first3_wave, "level": progress.level}
