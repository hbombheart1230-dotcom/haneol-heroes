extends GdUnitTestSuite
## 한 판 전체 (보고용, HH_HANSAN=1일 때만, 무대는 HH_STAGE (기본 한산), 영웅은 HH_HEROES (쉼표, 기본 넷), 근접 잡몹 수 배율 HH_SWARM): 네 영웅이 한산을 성장(tests/run_growth.gd)과 포격선(#114)과 함께 —
## 물결 → 3물결 중간 우두머리 무리 → 대장. 피하기·서툰 사람 × 씨앗 셋. 판 길이, 무리·대장 싸움 시간, 물결별 받은 피해, 포격 횟수.

const HINTS := {"yi_sun_sin": "순신", "gwanggaeto": "광개토", "sejong": "세종", "shin_saimdang": "사임당"}


func before() -> void:
	ChaseSwitch.apply_env()  # 보고용 전·후 (HH_NO_CHASE·HH_OLD_WALK)


func after() -> void:
	ChaseSwitch.restore()  # 같은 실행의 뒤 시험이 바뀐 값을 물려받지 않게


func after_test() -> void:
	BossSim.reset_globals()


func test_hansan_full_run_report() -> void:
	if OS.get_environment("HH_HANSAN") != "1":
		assert_bool(true).is_true()
		return
	var stage := OS.get_environment("HH_STAGE") if OS.get_environment("HH_STAGE") != "" else "hansan_1592"
	var heroes: Array = HINTS.keys() if OS.get_environment("HH_HEROES") == "" else OS.get_environment("HH_HEROES").split(",")
	for hero in heroes:
		var seeds: Array = [11, 23, 37] if OS.get_environment("HH_SEEDS") == "" else Array(OS.get_environment("HH_SEEDS").replace("_", ",").split(",")).map(func(x: String) -> int: return int(x))
		for s in seeds:  # HH_SEEDS: 씨앗 목록 (경계 판단은 씨앗 여섯)
			for miss in ([BossSim.SLOPPY_MISS] if OS.get_environment("HH_SLOPPY_ONLY") == "1" else [0.0, BossSim.SLOPPY_MISS]):  # HH_SLOPPY_ONLY: 서툰 봇만
				var st := ResourceLoader.load("res://data/stages/%s.tres" % stage, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
				st.hero_hint = HINTS[hero]
				if OS.get_environment("HH_NO_CALLS") == "1":  # 우두머리 대형 부르기 끄고 비교 (BossCalls)
					st.waves.call_formation = null
				if OS.get_environment("HH_SWARM") != "":  # 근접 잡몹 수 배율 비교 (WaveSwarm)
					st.waves.melee_count_mult = float(OS.get_environment("HH_SWARM"))
				if OS.get_environment("HH_SUMMON_EVERY") != "":  # 우두머리·중간 우두머리 주기 소환 비교 (SummonOverride)
					st.boss = SummonOverride.apply(st.boss)
					for w: WaveData in st.waves.waves:
						var g: Array[EnemyData] = []
						for e: EnemyData in w.elite_group:
							g.append(SummonOverride.apply(e))
						w.elite_group = g
				if OS.get_environment("HH_CAP_ADD") != "":  # 밀도 변형: 동시 상한 더하기
					st.waves.alive_cap_add = int(OS.get_environment("HH_CAP_ADD"))
				if OS.get_environment("HH_STAGGER") != "":  # 등장 간격(초)
					st.waves.spawn_stagger = float(OS.get_environment("HH_STAGGER"))
				if OS.get_environment("HH_ELITE_HEAL") != "":  # 중간 우두머리 물결 뒤 회복 비율 (견본)
					st.waves.elite_clear_heal = float(OS.get_environment("HH_ELITE_HEAL"))
				var sim := RunSim.new(self)
				sim.use_hazards = true
				await sim.setup_run(st, s, [], true)
				if OS.get_environment("HH_DIFF") != "":  # 난이도 (0 보통 · 1 어려움), 기본 보통
					SkillGrowthData.mode = int(OS.get_environment("HH_DIFF"))
				else:
					SkillGrowthData.mode = 0
				var r := sim.run_full(miss)
				var sc: Dictionary = r.get("scar", {})
				print("[scar] %s %s seed %d %s v3=%s every0=%s pick=%s diff=%d | %s boss %.1fs waves %.1fs picks %d merged %d top %d three %d first3 %d level %d | %s" % [stage, hero, s, "dodge" if miss == 0.0 else "sloppy", OS.get_environment("HH_V3"), OS.get_environment("HH_VFX_EVERY0"), OS.get_environment("HH_PICK"), SkillGrowthData.mode, "WIN" if r["won"] else "LOSE", r["boss_time"], r["wave_time"], int(sc.get("picks", -1)), int(sc.get("merged", -1)), int(sc.get("top", -1)), int(sc.get("three", -1)), int(sc.get("first3", -1)), int(sc.get("level", -1)), str(sc.get("per", ""))])
				print(RunSim.growth_line("%s %s seed %d %s" % [stage, hero, s, "dodge" if miss == 0.0 else "sloppy"], r)
					+ " | trio %.1fs | dmg %d | spawn widened %d stuck %d" % [r["mid_time"], RunSim.taken(r), sim.spawner.spawn_widened, sim.spawner.spawn_stuck])
				sim.free_all()
	assert_bool(true).is_true()
