extends GdUnitTestSuite
## 대형이 다 나오는지 (사용자 2026-12-01 시험판 9: "대형은 다 나오게 해 줘"). 보고만 (단언 없음).
## 보통 한 판 전체 (RunSim, 무대 장치 켬)에서 계획한 대형 묶음 수와 실제 나온 수:
##   계획 = 물결 대형(WaveData.formations) + 우두머리 부르기(boss_call_count 합) + 중간 우두머리 부르기(mid_calls)
##   나옴 = EnemySpawner.formation_counts wave·boss·mid, 버림 = dropped, 다시 시도 = retry (시뮬은 기다리지 않아 다시 시도 타이머가 안 돈다)
## 우두머리를 못 가면(진 판) 그 뒤 부르기는 계획에서 뺀다 (판이 끝나서).
## [formations] 줄. 전장마다 시험 하나 (씨앗 6 × 피하는 봇·서툰 봇).

const SEEDS := [11, 23, 37, 41, 53, 67]


func after_test() -> void:
	BossSim.reset_globals()


func test_hansan(timeout := 1500000) -> void:
	await _stage("hansan_1592")


func test_manchuria(timeout := 1500000) -> void:
	await _stage("manchuria_395")


func test_gyeongbok(timeout := 1500000) -> void:
	await _stage("gyeongbokgung_1433")


func test_chochungdo(timeout := 1500000) -> void:
	await _stage("chochungdo")


func _stage(id: String) -> void:
	var st := load("res://data/stages/%s.tres" % id) as StageTheme
	var wave_plan := 0
	for w: WaveData in st.waves.waves:
		wave_plan += w.formations.size()
	var boss_plan := 0
	for c in st.waves.boss_call_count:
		boss_plan += c
	var mid_plan := st.waves.mid_calls if st.waves.call_formation else 0
	if st.waves.call_formation == null:
		boss_plan = 0
	print("[formations] %s plan: wave %d, boss %d, mid %d" % [id, wave_plan, boss_plan, mid_plan])
	for miss in [0.0, BossSim.SLOPPY_MISS]:
		var sum := {"wave": 0, "boss": 0, "mid": 0, "dropped": 0, "retry": 0}
		var reached := 0
		for s in SEEDS:
			var sim := RunSim.new(self)
			sim.use_hazards = true
			await sim.setup_run(ResourceLoader.load("res://data/stages/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme, s)
			var r := sim.run_full(miss)
			sim.free_all()
			var f: Dictionary = r["formations"]
			for k in sum:
				sum[k] += int(f.get(k, 0))
			reached += 1 if float(r["boss_time"]) > 0.0 else 0
			print("[formations-run] %s %s seed %d: %s %s, died %s" % [id, "dodge" if miss == 0.0 else "sloppy", s,
				"WIN" if r["won"] else "LOSE", str(f), str(r["died_in"])])
		print("[formations] %s %s: wave %d/%d, boss %d/%d (reached boss %d), mid %d/%d, dropped %d, retry %d" % [id,
			"dodge" if miss == 0.0 else "sloppy", sum["wave"], wave_plan * SEEDS.size(), sum["boss"], boss_plan * reached, reached,
			sum["mid"], mid_plan * SEEDS.size(), sum["dropped"], sum["retry"]])
	assert_bool(true).is_true()  # 보고 sim (단언 없음): [formations] 줄을 읽는다
