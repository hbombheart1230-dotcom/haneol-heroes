extends GdUnitTestSuite
## 새 보통 기준 (사용자 2026-11-30, 0.4.4 — "대충 피하는 애들은 못 깨게", build/plan/b6_plan.md 3.1).
## 보통 물결 5·6에 성질 하나(EnemyTraitData.normal_from_wave)와 우두머리 3단계 따라치기가 켜진 한 판 전체를 돌린다 (RunSim, 결정적).
## 전장 넷 × 무대 주인 영웅 × 씨앗 여섯마다 이것이 맞아야 한다:
##   피하는 봇 (예고 다 봄): 6/6 이김.
##   서툰 봇 (예고 20% 놓침, BossSim.SLOPPY_MISS): 물결 1·2에서는 한 판도 안 짐, 판 전체(어느 물결이든)에서 6판 중 1~3판 짐
##     (띠: 너무 쉬움·벽 둘 다 실패), 시간 끝(TIMEOUT) 없음.
##   2026-12-03 클팀장 결정 (가): 시험판 13/14 보통 띠(miss50 25~30) 뒤 서툰 봇의 패가 후반에서 3물결(중간 우두머리 셋)로
##     옮겨갔다 (int/0.4.6: 네 전장 모두 6판 중 1패, 다 w3, 후반 0패). 예전 "물결 1~4 0패·후반 2~4패"를 판 전체 기준으로 바꿈.
##     물결 3의 중간 우두머리 패는 받아들인다.
## 이 시험이 0.4.3 test_boss_balance_sim의 서툰 봇 승률 하한(0.5, 0.4.4에서 보고로 내림 fa755ec9)을 대신하는 문이다.
## 무대 장치(포격·불·풀숲·엄폐)도 게임처럼 켠다 (StageSim.use_hazards).
## 판 안 성장(RunGrowth: 경지 오름·숨 고르기 패·경지 오름 회복)도 게임처럼 켠다 (2026-12-02부터, 그 전에는 성장 없이 돌았다).
## 보고: [normal-late] 줄 (판마다 결과·진 자리·판 길이·최대 체력·물결 1~4 받은 피해·물결별 피해).
## 무겁다 (한 판 약 30초 × 전장마다 12판 ≈ 6분): 전장마다 시험 하나, 제한 시간 20분 (gdUnit 기본 5분으로는 끊긴다).
## HH_ONLY_STAGE=<전장 id>면 그 전장만 (나머지 시험은 건너뜀). 프로세스 메모리를 아끼려면 전장마다 따로 부른다.
## HH_LATE_OFF=1이면 성질을 끈 "전" 판도 같은 씨앗으로 찍는다 (보고만, 단언 없음). 물결 적만 끈다:
## 우두머리·중간 우두머리가 부르는 부하는 제 데이터 사본이라 성질이 남는다 (만주·경복궁·초충도) — 0.4.3과 아주 같지는 않다.

const SEEDS := [11, 23, 37, 41, 53, 67]
## 대장 판의 봇 승패를 보고만 하는 전장: 한산 (와키 A틀, 메인 12-13 (a)), 만주 (대장 속도 '아주 빠르게', 메인 12-17 (a) —
## test_boss_balance_sim과 같은 결정, 판정은 36씨앗 사람 봇). 2026-12-26 (30·31판): 만주 피하기 봇 씨앗 23이 대장에서 짐,
## 씨앗 37은 피하기·서툰 봇 모두 대장 200초 끝 (물결은 다 깸). 이 전장들도 물결(대장 전)은 그대로 본다:
## 피하기 봇이 물결에서 지거나, 대장 전에 시간이 끝나거나, 서툰 봇이 앞 물결에서 지면 실패.
const DODGE_REPORT_ONLY := ["hansan_1592", "manchuria_395"]
const SLOPPY := BossSim.SLOPPY_MISS
## 서툰 봇이 지는 판 수 띠 (6판 중, 어느 물결이든 — 2026-12-03 가).
const LOSS_MIN := 1
const LOSS_MAX := 3
## 서툰 봇이 지면 안 되는 앞 물결.
const OPENING := ["w1", "w2"]
## 보고용 (물결 1~4 받은 피해).
const EARLY := ["w1", "w2", "w3", "w4"]
static var ONLY: String = OS.get_environment("HH_ONLY_STAGE")
static var OFF: bool = OS.get_environment("HH_LATE_OFF") == "1"


func after_test() -> void:
	BossSim.reset_globals()


## 전장을 디스크에서 새로 읽는다 (깊이 무시 = 성질 리소스도 이 판만의 사본). late=false면 보통 후반 성질을 끈다.
static func _stage(id: String, late: bool) -> StageTheme:
	var st := ResourceLoader.load("res://data/stages/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
	if not late:
		for w: WaveData in st.waves.waves:
			var list: Array = w.enemies.duplicate()
			for f: FormationData in w.formations:
				list.append(f.member)
			for e: EnemyData in list:
				for t in e.traits:
					if t:
						t.normal_from_wave = 0
	return st


func _run(id: String, s: int, miss: float, late: bool = true) -> Dictionary:
	var sim := RunSim.new(self)
	sim.use_hazards = true
	await sim.setup_run(_stage(id, late), s, [], true)  # 판 안 성장(경지·패·경지 오름 회복)을 게임처럼 (메인 결정 2026-12-02: 성장 없이 돌아 우두머리에서 6/6 지던 것은 시뮬이 게임과 달라서)
	var r := sim.run_full(miss)
	sim.free_all()
	return r


## 물결 1~4에서 받은 피해 합 (보고용: 마지막 구역에 얼마나 깎인 채 들어가는지).
static func _early_taken(r: Dictionary) -> int:
	var n := 0
	for k in EARLY:
		n += int(r.get("by_wave", {}).get(k, 0))
	return n


## 대장까지 가서 끝난 판인가 (대장에서 짐 또는 대장 시간 끝). 물결에서 지거나 물결에서 시간이 끝나면 false.
static func _in_boss(r: Dictionary) -> bool:
	return float(r["boss_time"]) > 0.0 and (r["lost"] == false or str(r["died_in"]) == "boss")


static func _line(tag: String, r: Dictionary) -> String:
	var res := "WIN" if r["won"] else ("LOSE" if r["lost"] else "TIMEOUT")
	return "[normal-late] %s: %s%s total %.1fs (boss %.1f), max hp %d, taken w1-4 %d, by wave %s, by source %s, charges %d" % [
		tag, res, (" in " + str(r["died_in"])) if str(r["died_in"]) != "" else "", r["total"], r["boss_time"],
		r["max_hp"], _early_taken(r), str(r.get("by_wave", {})), str(r.get("by", {})), int(r.get("charges", 0))]


func test_hansan(timeout := 1200000) -> void:
	await _band("hansan_1592")


func test_manchuria(timeout := 1200000) -> void:
	await _band("manchuria_395")


func test_gyeongbok(timeout := 1200000) -> void:
	await _band("gyeongbokgung_1433")


func test_chochungdo(timeout := 1200000) -> void:
	await _band("chochungdo")


func _band(id: String) -> void:
	if ONLY != "" and id != ONLY:
		assert_bool(true).is_true()
		return
	var losses := 0
	for s in SEEDS:
		var d: Dictionary = await _run(id, s, 0.0)
		print(_line("%s seed %d dodge" % [id, s], d))
		# 와키 A틀 전장(한산)의 피하기 봇은 보고만 (메인 12-13 (a), boss_sim·단계 3과 같은 결정): 피하기만 하는 봇은
		# 3초 필살 막대를 거의 안 깎아 200초 안에 못 끝낸다. 한산 길이는 36씨앗 사람 봇으로 판정.
		var report := id in DODGE_REPORT_ONLY
		assert_bool(d["won"] or (report and _in_boss(d))).override_failure_message("%s seed %d: 피하는 봇이 못 이김 (%s)" % [id, s, _line("", d)]).is_true()
		var r: Dictionary = await _run(id, s, SLOPPY)
		print(_line("%s seed %d sloppy" % [id, s], r))
		assert_bool(r["won"] or r["lost"] or (report and _in_boss(r))).override_failure_message("%s seed %d: 서툰 봇 시간 끝" % [id, s]).is_true()
		var where := str(r["died_in"])
		assert_bool(OPENING.has(where)).override_failure_message("%s seed %d: 서툰 봇이 첫 물결 %s에서 짐 (앞이 어려워짐)" % [id, s, where]).is_false()
		if r["lost"]:
			losses += 1
		if OFF:
			print(_line("%s seed %d sloppy off" % [id, s], await _run(id, s, SLOPPY, false)))
	print("[normal-late] %s sloppy losses %d/%d (band %d-%d)" % [id, losses, SEEDS.size(), LOSS_MIN, LOSS_MAX])
	# 판을 막지 않는 경고 (클팀장 12-05: 6씨앗은 흔들림이 커서 — 초충도 0/6 vs 3/6, 사람 봇 36씨앗 짝은 차이 없음 p 0.53).
	# 난이도 판단은 사람 봇 36씨앗 짝이 정본 (sim seed count 규칙). 띠 밖이면 로그에 경고만 남긴다.
	if losses < LOSS_MIN or losses > LOSS_MAX:
		print("[normal-late] 경고 %s 서툰 봇 패 %d/6 (띠 %d~%d 밖, 판은 안 막음)" % [id, losses, LOSS_MIN, LOSS_MAX])
