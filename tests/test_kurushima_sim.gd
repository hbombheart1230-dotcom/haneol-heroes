extends GdUnitTestSuite
## 명량 구루시마 보통 우두머리전 시뮬 (tests/boss_sim.gd, 결정적) — 한산 수군 장수와 같은 판(한산 무대 성장·한산 지도)에서 나란히.
## 성장은 한산 무대 물결 (명량 물결은 아직 임시 적이라, 순신 2는 한산 다음 전장). 결과는 [kurushima-sim] 줄 (보고용).
## 지켜야 하는 것만 단언: 이긴 판이면 두 번 전환하고, 막힘·부하 폭주가 없다. 이김은 보고만 — 판정은 tools/sim/owner_gate.py (test_boss_balance_sim 규칙).
## HH_SEEDS=n이면 씨앗 n개 (기본 1), HH_SLOW=1이면 서툰 봇(예고 30% 놓침)도.
## 짝 재기(전·후 견주기)는 한 프로세스에 한 판이 규칙: 앞 판이 뒤 판에 남기는 것이 있어, 같은 씨앗도 묶음 속과 혼자 돌린 값이 다를 수 있다.

const BAL := preload("res://tests/test_boss_balance_sim.gd")
const BOSSES := {"kurushima": "res://data/enemies/myeongnyang_kurushima.tres", "hansan": "res://data/enemies/waegun_commander.tres"}
const STAGE := "hansan_1592"
## 싸움터 (12-26): 대장마다 제 전장의 대장 구역 — 걸을 수 있는 땅과 대장이 서는 자리. 전에는 땅의 끝이 없어 피하기 봇이 1,600px 밖까지 달아났고,
## 걷지 못하는 구루시마가 그동안 못 친 것이 막힘 10~12초로 잡혔다 (진짜 명량 보통 10판: 가장 긴 멍함 3.1초).
const FIELD := {"kurushima": "myeongnyang_1597", "hansan": "hansan_1592"}


func after_test() -> void:
	BossSim.reset_globals()


func _seeds() -> Array:
	var n := maxi(int(OS.get_environment("HH_SEEDS")), 1)
	var out := []
	for i in n:
		out.append(11 + i * 12)
	return out


func _run(boss: String, hero: String, s: int, miss: float) -> Dictionary:
	var c: Array = BAL.HEROES[hero]
	var grown: Array = await GrownHeroes.take(self, hero, s, GrownHeroes.At.BOSS, STAGE)
	var sim := BossSim.new(self)
	sim.use_hero("res://data/heroes/%s.tres" % hero, c[0], c[1])
	sim.hero_override = grown[0]
	if "start_hp_ratio" in sim:  # 물결에서 깎인 채 (int/0.4.6 시뮬 맞추기, v05 바탕엔 없음)
		sim.set("start_hp_ratio", grown[2])
	if sim.has_method(&"on_stage"):
		sim.call(&"on_stage", STAGE, grown[0])
	var zones := (load("res://data/stages/%s.tres" % FIELD[boss]) as StageTheme).zones.filter(func(z: Resource) -> bool: return z.get("has_boss_at") == true)
	assert_int(zones.size()).is_equal(1)
	await sim.setup(BAL.boss_for(BOSSES[boss], grown[0]), s, zones[0].get("boss_at"))
	sim.player.walk_area = zones[0].get("walk_area")
	sim.spawner.walk_area = zones[0].get("walk_area")
	sim.miss_rate = miss
	var r := sim.run(BossSim.Bot.DODGE, 200.0)
	sim.free_all()
	return r


func test_kurushima_normal_beside_hansan() -> void:
	var slow := OS.get_environment("HH_SLOW") == "1"
	var only := OS.get_environment("HH_ONLY_HERO")
	for hero in BAL.HEROES:
		if only != "" and hero != only:
			continue
		for boss in BOSSES:
			var times: Array[float] = []
			var took := 0
			var sloppy := 0
			var stun := 0.0
			var mins := 0
			var free_max := 0.0  # 휘청 뺀 가장 긴 공격 간격 (막힘 기준 9.0까지 여유 보기)
			for s in _seeds():
				var r: Dictionary = await _run(boss, hero, s, 0.0)
				var label := "%s vs %s seed %d" % [hero, boss, s]
				var bd := load(BOSSES[boss]) as EnemyData
				if boss != "hansan":  # 한산(와키 4기술)에서 피하기만 하는 봇은 보고만 (메인 12-13: 피하기 봇만 실패면 보고만 — 3초 필살 막대를 거의 안 쳐 200초 컷에 걸림; 판정은 36씨앗 사람 봇)
					if not r["won"]:  # 이김은 보고만: 옛 피하기 손이라 판정하지 않는다 (12-25 메인). 주인 영웅은 진짜 판의 봇 16으로 (tools/sim/owner_gate.py)
						print("[boss-win] %s: 못 이김 (보고만)" % (label))
					else:
						assert_int(r["phase"]).is_equal(UnframedBoss.final_phase(bd))  # 보스 틀 와키자카는 단계 하나 (메인 12-09 승인)
				assert_array(FightRhythm.problems(r, label, 9.0)).is_empty()
				assert_int(BAL.minion_peak(r, bd)).override_failure_message("%s minions %d > cap %d" % [label, BAL.minion_peak(r, bd), BAL.minion_cap(bd)]).is_less_equal(BAL.minion_cap(bd))  # 와키자카는 무리 부르기 근접 상한 (메인 12-11 (a))
				times.append(r["time"])
				took += int(r["damage"])
				stun = maxf(stun, FightRhythm.stun_ratio(r))
				mins = maxi(mins, int(r["max_minions"]))
				for g in r.get("gaps_free", []):
					free_max = maxf(free_max, float(g))
				if slow:
					var sl: Dictionary = await _run(boss, hero, s, BossSim.SLOPPY_MISS)
					sloppy += 1 if sl["won"] else 0
			var mean := 0.0
			for x in times:
				mean += x
			mean /= times.size()
			print("[kurushima-sim] %-14s %-10s dodge mean %5.1fs (%4.1f~%4.1f) took %4d stun %3.0f%% free gap max %4.1fs minions max %d sloppy %d/%d" % [hero, boss,
				mean, times.min(), times.max(), took, stun * 100.0, free_max, mins, sloppy, _seeds().size() if slow else 0])
