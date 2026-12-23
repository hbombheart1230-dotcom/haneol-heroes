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


func begin(player: Player, caster: SkillCaster, atk: AutoAttack, sp: EnemySpawner, seed_value: int, clock: Callable) -> void:
	var cfg := ResourceLoader.load(RUN_PATH, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as RunConfig
	count = cfg.choice_count
	progress = RunProgress.new(cfg)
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
		progress.stacks[m.id] = int(progress.stacks.get(m.id, 0)) + 1
		picks.append("*" + String(m.id))
	for g in gains:
		var pool := build.hero.upgrade_pool
		var choices: Array[UpgradeDef] = pool.roll(rng, progress.stacks, count, func(x: UpgradeDef) -> bool: return UpgradeEffect.useful(build, x) and not build.card_capped(x, 1)) if pool else []  # main과 같게 (난이도 맨 위 단계 넘는 패 빼기)
		choices = FillerCards.top_up(choices, count, rng) if pool else choices  # main과 같게 (모자라면 기본 보상 패, 12-15 '나')
		if choices.is_empty():
			break
		var u: UpgradeDef = choices[0]
		var top := BranchLock.top(build.hero.upgrade_pool, u, progress.stacks)  # main과 같게 (고르기 전 값)
		build.apply(u)
		if u is FillerCard:
			(u as FillerCard).use(build.player)  # main과 같게 (판 안에서 바로)
		progress.stacks[u.id] = int(progress.stacks.get(u.id, 0)) + 1
		for i in mini(g, top - int(progress.stacks.get(u.id, 0)) + 1) - 1:  # 한 번에 여러 단계 (main과 같은 식)
			if build.card_capped(u, 1):  # 난이도 맨 위 단계 문턱 앞에서 멈춤 (main과 같게)
				break
			build.apply(u)
			progress.stacks[u.id] = int(progress.stacks.get(u.id, 0)) + 1
		picks.append("%s×%d<%s>" % [u.id, g, "/".join(choices.map(func(x: UpgradeDef) -> String: return String(x.id)))])  # 고른 것<제시된 것> (늘 첫 장, 12-20)
