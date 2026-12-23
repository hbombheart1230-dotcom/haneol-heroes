extends GdUnitTestSuite
## 순신 해룡참 '한 마무리에 한 번' 문 (FinisherOnce, 12-22 frame-gate): 판을 손으로 굴리는 시뮬에서도 마무리마다 다시 열린다.
## 예전 문은 Engine.get_physics_frames() 차이 — 손 시뮬(BossSim·StageSim·화력 손 틀)은 판 내내 엔진 프레임이 그대로라 판에 한 번만 열렸다.
## 결과 줄 [frame-gate] = 판마다 마무리 수·문이 열린 수 (보고에 씀).

const HERO_PATH := "res://data/heroes/yi_sun_sin.tres"
const BOSS_PATH := "res://data/enemies/waegun_commander.tres"
const STAGE_PATH := "res://data/stages/hansan_1592.tres"
const SEEDS := [11, 23]
const FIGHT := 30.0

var _t := 0.0


func before_test() -> void:
	BossSim.reset_globals()  # EnemyAttack.clock 비움 (게임 길에서 시작)
	FinisherOnce.reset()  # 셈은 정적 — 앞 스위트(test_yi_forms 등)의 문 열림이 넘어오지 않게


func after_test() -> void:
	BossSim.reset_globals()
	FinisherOnce.reset()


func _player() -> Player:
	var p := Player.new()
	p.hero = load(HERO_PATH) as HeroData
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(auto_free(p))
	return p


## 손 시계로 마무리 6번 (0.8초마다) + 마무리마다 0.3초 뒤 메아리: 문은 마무리마다 열리고 메아리는 막는다.
func test_gate_reopens_every_finisher_on_a_hand_clock() -> void:
	_t = 100.0
	EnemyAttack.clock = func() -> float: return _t
	var ctx := SkillContext.new()
	ctx.player = _player()
	var s: HaeryongSkill = (load(HERO_PATH) as HeroData).kit.tap.duplicate()
	s.finish_blades = 8
	s.storm_every = 1  # 문 시험: 매번 나가게 (세 번에 한 번은 test_yi_three_cards)
	var fired := 0
	for i in 6:
		fired += 1 if s.storm_blades(ctx) > 0 else 0
		_t += 0.3
		assert_int(s.storm_blades(ctx)).is_equal(0)  # 노도 메아리 (0.3초 뒤 다시 쓰기)
		_t += 0.5
	assert_int(fired).is_equal(6)
	assert_int(FinisherOnce.opened(HaeryongSkill.STORM_KEY)).is_equal(6)


## 시뮬 길 걸음 맞춤: 1/60초 44걸음은 막고 45걸음(= 예전 FOLLOW_GAP_FRAMES 45)에 연다 — 실수 덧셈으로 0.75를 살짝 밑돌아도.
func test_gate_opens_on_the_45th_tick_like_the_old_frame_gate() -> void:
	_t = 0.0
	EnemyAttack.clock = func() -> float: return _t
	var p := _player()
	assert_bool(FinisherOnce.open(p, &"k", HaeryongSkill.FOLLOW_GAP, HaeryongSkill.FOLLOW_GAP_FRAMES)).is_true()
	for i in 44:
		_t += 1.0 / 60.0
	assert_bool(FinisherOnce.open(p, &"k", HaeryongSkill.FOLLOW_GAP, HaeryongSkill.FOLLOW_GAP_FRAMES)).is_false()
	_t += 1.0 / 60.0
	assert_bool(FinisherOnce.open(p, &"k", HaeryongSkill.FOLLOW_GAP, HaeryongSkill.FOLLOW_GAP_FRAMES)).is_true()


## 게임 길 (결정 시계 없음): 예전 규칙 그대로 물리 틱 45 — 44틱은 막고 45틱에 연다.
func test_game_path_uses_physics_frames() -> void:
	assert_bool(EnemyAttack.clock.is_valid()).is_false()
	var p := _player()
	assert_bool(FinisherOnce.open(p, &"g", HaeryongSkill.FOLLOW_GAP, HaeryongSkill.FOLLOW_GAP_FRAMES)).is_true()
	assert_bool(FinisherOnce.open(p, &"g", HaeryongSkill.FOLLOW_GAP, HaeryongSkill.FOLLOW_GAP_FRAMES)).is_false()  # 같은 틱 (메아리)
	var f0 := Engine.get_physics_frames()
	while Engine.get_physics_frames() - f0 < 44:
		await get_tree().physics_frame
	assert_bool(FinisherOnce.open(p, &"g", HaeryongSkill.FOLLOW_GAP, HaeryongSkill.FOLLOW_GAP_FRAMES)).is_false()
	while Engine.get_physics_frames() - f0 < 45:
		await get_tree().physics_frame
	assert_bool(FinisherOnce.open(p, &"g", HaeryongSkill.FOLLOW_GAP, HaeryongSkill.FOLLOW_GAP_FRAMES)).is_true()


## 시계가 거꾸로 가면 (시뮬 판 사이 되돌림) 문을 연다 — 영영 닫히지 않게.
func test_clock_going_back_opens() -> void:
	_t = 10.0
	EnemyAttack.clock = func() -> float: return _t
	var p := _player()
	assert_bool(FinisherOnce.open(p, &"b", HaeryongSkill.FOLLOW_GAP, HaeryongSkill.FOLLOW_GAP_FRAMES)).is_true()
	_t = 5.0
	assert_bool(FinisherOnce.open(p, &"b", HaeryongSkill.FOLLOW_GAP, HaeryongSkill.FOLLOW_GAP_FRAMES)).is_true()


## 셈 비우기: reset 뒤 0 (정적 셈이 시험 사이로 새지 않음).
func test_tally_reset() -> void:
	var p := _player()
	FinisherOnce.open(p, &"r", HaeryongSkill.FOLLOW_GAP, HaeryongSkill.FOLLOW_GAP_FRAMES)
	assert_int(FinisherOnce.opened(&"r")).is_equal(1)
	FinisherOnce.reset()
	assert_int(FinisherOnce.opened(&"r")).is_equal(0)


## 칼 갈래 패 둘(검기 폭풍·이어 베기)을 단 순신 (자료 사본).
func _branch_yi() -> HeroData:
	var hero := ResourceLoader.load(HERO_PATH, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
	var tap := hero.kit.tap as HaeryongSkill
	tap.finish_blades = 8
	tap.counter_follow_ratio = 0.6
	return hero


## 마무리 시각들로 문 규칙을 다시 셈 (기대값).
static func _expected(times: Array) -> int:
	var n := 0
	var last := -INF
	for t: float in times:
		if t - last >= HaeryongSkill.FOLLOW_GAP - FinisherOnce.EPS:
			n += 1
			last = t
	return n


func _watch(sim: BossSim, times: Array) -> void:
	sim.player.grant_invulnerability(100000.0)
	sim.caster.skill_started.connect(func(_slot: int, def: SkillDef) -> void:
		if def is HaeryongSkill:
			times.append(EnemyAttack.now_sec()))


func _check(tag: String, s: int, times: Array) -> void:
	var storm := FinisherOnce.opened(HaeryongSkill.STORM_KEY)
	var follow := FinisherOnce.opened(HaeryongSkill.FOLLOW_KEY)
	print("[frame-gate] driver=%s seed=%d finishers=%d expected=%d storm=%d follow=%d tally=%s" % [tag, s, times.size(), _expected(times),
		storm, follow, str(FinisherOnce.tally)])
	assert_int(times.size()).is_greater_equal(5)
	assert_int(storm).is_equal(_expected(times))
	assert_int(follow).is_equal(_expected(times))


func test_boss_sim_reopens_gate_every_finisher(timeout := 600000) -> void:
	for s: int in SEEDS:
		FinisherOnce.reset()
		var sim := BossSim.new(self)
		sim.hero_override = _branch_yi()
		await sim.setup(ResourceLoader.load(BOSS_PATH, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData, s)
		var times: Array = []
		_watch(sim, times)
		sim.run(BossSim.Bot.TAP, FIGHT)
		_check("boss_sim", s, times)
		sim.free_all()


func test_stage_sim_reopens_gate_every_finisher(timeout := 600000) -> void:
	for s: int in SEEDS:
		FinisherOnce.reset()
		var sim := StageSim.new(self)
		sim.hero_override = _branch_yi()
		sim.grow = false
		sim.contact = false
		await sim.setup_stage(ResourceLoader.load(STAGE_PATH, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme, s)
		var times: Array = []
		_watch(sim, times)
		sim.run_waves(FIGHT)
		_check("stage_sim", s, times)
		sim.free_all()
