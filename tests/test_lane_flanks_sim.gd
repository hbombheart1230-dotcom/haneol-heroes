extends GdUnitTestSuite
## 빠질 길 막기 재기 (작은 결정적 시뮬): 우두머리 판(BossSim)에서 돌진 하나만 쓰게 두고, 영웅을 줄 위 여러 거리에 세워
## 피하는 봇(SimDodge: 예고 끝 0.32초 전 옆으로)·배운 봇(띠까지 보고 빈 방향)이 받는 피해를 띠 있음/없음으로 센다.
## 기대: 띠 없음 → 피하는 봇 0 / 띠 있음 → 피하는 봇이 맞음 / 배운 봇 → 다시 0 (길이 남아 있다).
## 우두머리 싸움 전체(test_boss_balance_sim)에서는 봇이 우두머리에 붙어 있어 돌진을 거의 받지 않아 이 차이가 잘 안 보인다.

const LANE_BOSSES := ["res://data/enemies/waegun_commander.tres", "res://data/enemies/boss_general.tres",
	"res://data/enemies/jurchen_chieftain.tres"]
const DT := 1.0 / 60.0
const DISTS := [200.0, 260.0]


func after_test() -> void:
	SimDodge.LEARNED = OS.get_environment("HH_LEARNED") != "0"
	BossSim.reset_globals()


## 한 판: 돌진 하나 → 받은 피해.
func _one(path: String, flanks: bool, learned: bool, dist: float, s: int) -> int:
	SimDodge.LEARNED = learned
	var d := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
	if not flanks:
		d = d.duplicate() as EnemyData
		d.boss_feel = d.boss_feel.duplicate() as BossFeelData
		d.boss_feel.lane_flanks = null
	var lane: EnemyAttackData = null
	var pool: Array = []  # 와키 보통 4기술엔 돌진이 없다 — 어려움·지옥 뽑기(3연 돌진)에서 (12-13)
	if d.boss_feel and d.boss_feel.draw_pool:
		pool = d.boss_feel.draw_pool.skills
	for l in [d.patterns] + d.phases.map(func(ph: BossPhaseData) -> Array: return ph.patterns) + [pool]:
		for a: EnemyAttackData in l:
			if lane == null and a.kind == EnemyAttackData.Kind.CHARGE:
				lane = a
	var sim := BossSim.new(self)
	sim.contact = false
	await sim.setup(d, s, Vector2.ZERO)
	var only := lane.duplicate() as EnemyAttackData
	only.follow_up = null
	only.trigger_range = 9999.0
	sim.boss.attack.set_patterns([only])
	sim.boss.attack._cooldown = 0.0
	sim.player.global_position = Vector2(0, dist)
	var hp := sim.player.health.current
	var res := {"by": {}, "hits": {}}
	var t := 0.0
	var struck := false
	var after := 0.0
	while t < 12.0:  # 등장 연출(공격 잠깐 멈춤) 뒤 첫 돌진까지
		t += DT
		sim._t += DT
		var list := sim.enemies()
		SimDodge.dodge(sim, list)
		sim.dash_frame = sim.player.is_dashing()  # 마지막 내닫기 틀도 접촉 무적 (sim_parity #7)
		sim.player._physics_process(DT)
		sim._tick_world(list, res)
		if sim.boss.attack.state == EnemyAttack.State.RECOVER:
			struck = true
		if struck:
			sim.boss.attack.hold_left = 9.0  # 한 번만
			after += DT
			if after > 0.6:  # 늦게 터지는 옆 띠까지
				break
		elif sim.boss.attack.state != EnemyAttack.State.WINDUP:
			sim.player.global_position = Vector2(0, dist) + sim.boss.global_position  # 예고 전엔 거리 지키기 (우두머리가 다가와도)
	var took := hp - sim.player.health.current
	assert_bool(struck).override_failure_message("돌진이 안 나옴 %s" % path.get_file()).is_true()
	sim.free_all()
	return took


func test_flanks_catch_the_sideways_bot_but_leave_a_path() -> void:
	var off := 0
	var on := 0
	var learned := 0
	var n := 0
	for path: String in LANE_BOSSES:
		for dist: float in DISTS:
			off += 1 if await _one(path, false, false, dist, 7) > 0 else 0
			on += 1 if await _one(path, true, false, dist, 7) > 0 else 0
			learned += 1 if await _one(path, true, true, dist, 7) > 0 else 0
			n += 1
	print("[lane-flanks-sim] side-dash bot hit: flanks off %d/%d, flanks on %d/%d; learned bot (flanks on) %d/%d" % [off, n, on, n, learned, n])
	assert_int(off).is_equal(0)  # 띠 없으면 피하는 봇은 안 맞는다 (지금과 같음)
	assert_int(on).is_greater_equal(n / 2)  # 띠가 있으면 옆으로 빠지는 버릇이 맞는다
	assert_int(learned).is_equal(0)  # 길이 남아 있다
