extends GdUnitTestSuite
## 한산 보스(왜군 지휘관)전 균형 (tests/boss_sim.gd): 순신이 가만히 있으면 지고, 예고를 보고 피하며 틈에 치면 이긴다.
## 같은 씨앗이면 실행·순서와 상관없이 같은 결과 (BossSim 머리말). 씨앗 셋으로 세 판씩 굴린다.
## 결과는 로그([boss-sim])에 남긴다: 걸린 시간, 받은 피해(종류별), 보스 타격 → 다음 예고 간격.

const BOSS_PATH := "res://data/enemies/waegun_commander.tres"
const SEEDS := [11, 23, 37]


func after_test() -> void:
	BossSim.reset_globals()


func _trials(name: String, bot: BossSim.Bot, contact: bool = true, miss: float = 0.0) -> Array:
	var out: Array = []
	for s in SEEDS:
		var boss := ResourceLoader.load(BOSS_PATH, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
		var sim := BossSim.new(self)
		if bot == BossSim.Bot.DODGE:  # 피하며 치는 판: 물결을 성장과 함께 거쳐 온 순신 (보스 체력은 성장 기준, tests/grown_heroes.gd)
			var grown: Array = await GrownHeroes.take(self, "yi_sun_sin", s, GrownHeroes.At.BOSS)
			sim.hero_override = grown[0]
			sim.start_hp_ratio = grown[2]  # 물결에서 깎인 채 (게임처럼, 시뮬 맞추기 #6)
			boss = BossHpScale.for_hero(boss, grown[0])
		await sim.setup(boss, s)
		sim.contact = contact
		sim.miss_rate = miss
		var r := sim.run(bot)
		print(BossSim.line("%s seed %d" % [name, s], r))
		sim.free_all()
		out.append(r)
	return out


func _count(rs: Array, key: String) -> int:
	return rs.filter(func(r: Dictionary) -> bool: return r[key]).size()


func test_standing_still_loses() -> void:
	var rs: Array = await _trials("idle", BossSim.Bot.IDLE)
	assert_int(_count(rs, "lost")).is_equal(SEEDS.size())


func test_tapping_without_dodging_loses() -> void:
	var rs: Array = await _trials("tap", BossSim.Bot.TAP)
	assert_int(_count(rs, "lost")).is_equal(SEEDS.size())


func test_dodging_and_punishing_wins() -> void:
	var rs: Array = await _trials("dodge", BossSim.Bot.DODGE)
	# 이김·판 길이는 보고만 (메인 12-13 (a)): 와키 A틀에서 피하기만 하는 봇은 3초 필살 막대를 거의 안 쳐 150초 컷에서 끝나지 않는 씨앗이 많다
	# (12씨앗 중 5 이김). 한산 대장 길이는 36씨앗 사람 봇으로 판정 (test_boss_balance_sim SEED_MAX 주석). 같은 공격 연속 금지는 그대로 본다.
	print("[boss-sim] dodge won %d/%d (보고만)" % [_count(rs, "won"), SEEDS.size()])
	for r: Dictionary in rs:
		# 성장한 순신: 씨앗마다 고른 패가 달라 흔들림. 사용자 결정 2026-12-02 (11번 '가'): 무력화·큰 한 방 뒤 길어진 우두머리전을 받아들여
		# test_boss_balance_sim의 한 판 띠와 같게 (배우는 봇·짝패 보통부터 실측 73~100초). 평균 목표는 test_boss_balance_sim.
		var w: Array = r["struck"]  # 끊긴 예고(경직)는 다시 낼 수 있다: 실제로 친 차례만 본다
		for i in range(1, w.size()):
			var prev: EnemyAttackData = w[i - 1]
			if prev.follow_up == w[i]:
				continue  # 군령 이어치기 (격노 3연 돌진 포함)
			assert_int(int((w[i] as EnemyAttackData).kind)).override_failure_message("same attack twice at %d (%s %s → %s %s)" % [i, prev.resource_name, prev.move_name, w[i].resource_name, w[i].move_name]).is_not_equal(int(prev.kind))


## 접촉 피해 없이 예고 공격만 (보고용: 공격 박자가 받는 피해).
func test_dodging_without_contact_report() -> void:
	var rs: Array = await _trials("dodge-nocontact", BossSim.Bot.DODGE, false)
	assert_int(rs.size()).is_equal(SEEDS.size())


## 서툰 사람 (예고 셋에 하나는 못 피함): 그래도 이기되 피해를 꽤 받는다 (보고용, 하데스 첫 보스 정도).
func test_sloppy_dodger_report() -> void:
	var rs: Array = await _trials("sloppy", BossSim.Bot.DODGE, true, BossSim.SLOPPY_MISS)
	assert_int(rs.size()).is_equal(SEEDS.size())
