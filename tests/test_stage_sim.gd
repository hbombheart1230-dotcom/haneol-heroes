extends GdUnitTestSuite
## 네 무대 물결 (tests/stage_sim.gd): 무대의 영웅이 피하며 치면 세 물결을 다 깨고 보스가 나온다 — 막힘 없이,
## 한산과 비슷한 시간에. 같은 씨앗이면 같은 결과. 결과는 로그([stage-sim])에 남긴다.
## 짝 재기(전·후 견주기)는 한 프로세스에 한 판이 규칙: 앞 판이 뒤 판에 남기는 것이 있어, 같은 씨앗도 묶음 속과 혼자 돌린 값이 다를 수 있다.

const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]
## 씨앗 셋 (정예 변종·등장 자리가 달라진다): 길이는 세 판 평균으로 비교.
## HH_SEEDS=6이면 씨앗 여섯 (균형 확정용 재기).
static var SEEDS: Array = [11, 23, 37, 41, 53, 67] if OS.get_environment("HH_SEEDS") == "6" else [11, 23, 37]
## 길이 비교(test_stage_length_and_damage_match_hansan)는 늘 씨앗 여섯 (메인 2026-12-01: 셋으로는 초충도가 씨앗 따라 ±5초 흔들려
## 한도 ×1.35에 들락날락 — 잣대는 그대로, 측정만 안정). 무거우니 클라우드에서만 (sim 시험).
const MEAN_SEEDS := [11, 23, 37, 41, 53, 67]
var _runs := {}


func after_test() -> void:
	BossSim.reset_globals()


## contact = false면 접촉 피해를 세지 않는다 (봇은 둘러싸여도 제자리라 접촉이 지나치게 크다: 예고 공격만 비교).
func _run(id: String, s: int, contact: bool = true) -> Dictionary:
	var key := "%s/%d/%s" % [id, s, contact]
	if _runs.has(key):
		return _runs[key]
	var st := ResourceLoader.load("res://data/stages/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
	var sim := StageSim.new(self)
	sim.contact = contact
	await sim.setup_stage(st, s)
	var r := sim.run_waves()
	print(StageSim.stage_line("%s seed %d%s" % [id, s, "" if contact else " no-contact"], r))
	sim.free_all()
	_runs[key] = r
	return r


## 물결 흐름 (막힘·장애물 속 등장·화면 상한·적 수)은 접촉 피해 없이 세 씨앗 모두에서 본다 (봇 생존과 따로).
func test_every_stage_reaches_the_boss_without_stalling() -> void:
	for id in STAGES:
		for s in SEEDS:
			var r: Dictionary = await _run(id, s, false)
			var line := StageSim.stage_line("%s seed %d no-contact" % [id, s], r)
			assert_bool(r["boss"]).override_failure_message(line).is_true()
			var st: StageTheme = load("res://data/stages/%s.tres" % id)
			assert_int((r["cleared"] as Array).size()).override_failure_message(line).is_equal(st.waves.waves.size())  # 물결 다 (한산 배 옮기기 6, 나머지 4), 그 뒤 보스
			assert_float(r["stall"]).override_failure_message(line).is_less(1.0)  # 숨 고르기 뒤 다음 물결이 바로
			assert_int(r["blocked"]).override_failure_message(line).is_equal(0)  # 장애물 속 등장 없음
			var planned := 2  # 정예(중간 보스) + 보스
			for w: WaveData in st.waves.waves:
				planned += w.enemies.size()
			assert_int(r["spawned"]).override_failure_message(line).is_greater_equal(planned)  # 물결 적 다 + 정예 + 보스 (중간 보스 소환은 더)
			assert_int(r["max_alive"]).override_failure_message(line).is_less_equal(st.waves.max_alive + st.waves.alive_cap_add + 1)  # 화면 상한 (밀도 더하기 + 정예 한 마리)


## 접촉 피해까지 켜면 봇(둘러싸여도 제자리)이 씨앗마다 크게 갈린다 (한산: 같은 코드에서 피해 0 ↔ 접촉 100이 씨앗만 바꿔 뒤집힘):
## 한 씨앗으로 정하지 않고 세 씨앗 중 둘 이상에서 보스까지 산다.
func test_hero_survives_contact_on_most_seeds() -> void:
	for id in STAGES:
		var alive := 0
		var lines: PackedStringArray = []
		for s in SEEDS:
			var r: Dictionary = await _run(id, s)
			alive += int(r["boss"])
			lines.append(StageSim.stage_line("%s seed %d" % [id, s], r))
		assert_int(alive).override_failure_message("
".join(lines)).is_greater_equal(SEEDS.size() - 1)


## 한산 대비 길이 위 한도 (없으면 1.35). 초충도 1.6 (메인 결정 2026-12-02, 사용자 사양 긴 내닫기 1.7배 유지): 사임당의 긴 내닫기가
## 대부분 옆 비키기라 멀리 갔다 돌아와 1~4물결이 느려졌다 (420초 한도 6씨앗 평균 127.6 / 한산 86.4 = 1.48배, 바탕 21a7562a도 1.73배로
## 이미 넘던 칸). 까닭과 탐침은 StageSim.LIMIT 주석.
const LENGTH_MAX := {"chochungdo": 1.6}
## 아래 한도 (없으면 0.65). 경복궁 0.55 (메인 12-10 승인): 순신 1·2·3타 닿는 멈춤(맞춤 12-09)으로 한산 물결이 94.3 → 102.2초,
## 경복궁 63.3 → 60.7초라 0.594 (19.0도 0.671로 한도 곁). 사람 닮은 봇 36씨앗으로는 노량 34→35, 명량 32→24(띠 안).
const LENGTH_MIN := {"gyeongbokgung_1433": 0.55}


## 맞은 피해 몫 (판 내내 맞은 예고 공격의 합 ÷ 체력, 2026-12-24 — 전엔 끝에 모자란 체력이라 물결마다 회복한 뒤 늘 0). 기준 = 씨앗 열둘
## (한 프로세스에 한 판)의 평균 + 3 × 표준편차 ÷ √6, 0.05로 올림. 잰 평균: 한산 0.09 · 만주 0.37 · 경복궁 0.23 · 초충도 0.33.
const SHARE_MAX := {"hansan_1592": 0.25, "manchuria_395": 0.7, "gyeongbokgung_1433": 0.45, "chochungdo": 0.75}
## 한 번 맞을 때 몫 (네 무대 합쳐, 잰 값 0.13, 여섯씩 묶어 0.12~0.15): 피해가 두 배가 되어도 합은 기준을 안 넘을 수 있어 따로 본다.
const HIT_MAX := 0.19


## 무대 길이·받는 예고 공격 피해가 한산과 비슷하다 (물결만, 보스 전까지, 접촉 피해 빼고).
func test_stage_length_and_damage_match_hansan(timeout := 1800000) -> void:
	var base: Array = await _mean("hansan_1592")
	assert_float(base[1]).override_failure_message("한산 맞은 몫 %.2f" % base[1]).is_less(SHARE_MAX["hansan_1592"])
	for id in STAGES.slice(1):
		var m: Array = await _mean(id)
		var msg := "%s mean time %.1f (한산 %.1f), damage share %.2f (한산 %.2f)" % [id, m[0], base[0], m[1], base[1]]
		print("[stage-sim] " + msg)
		assert_float(m[0]).override_failure_message(msg).is_between(base[0] * LENGTH_MIN.get(id, 0.65), base[0] * LENGTH_MAX.get(id, 1.35))  # 영웅 기술 차이 (세종 글자 고리·사임당이 떼를 더 빨리 쓴다)
		assert_float(m[1]).override_failure_message(msg).is_less(SHARE_MAX[id])  # 피하며 치면 물결에서 죽지 않는다
	var rs: Array = []
	for id in STAGES:
		for s in MEAN_SEEDS:
			rs.append(await _run(id, s, false))  # 위에서 돌린 판 그대로 (_runs)
	var hit := SimCounters.hit_share(rs)
	print("[stage-sim] 한 번 맞을 때 몫 %.3f (기준 %.2f)" % [hit, HIT_MAX])
	assert_float(hit).override_failure_message("한 번 맞을 때 체력의 %.2f" % hit).is_less(HIT_MAX)


## 씨앗 평균 [4물결이 끝난 초 (_wave_time, 정예·중간 보스와 싸운 시간 빼고: 한산만 중간 보스라 잡몹 물결 길이를 비교), 받은 피해 ÷ 영웅 체력].
## 진 판은 시간 대신 한도(StageSim.LIMIT, 420초 — 까닭은 StageSim.LIMIT).
func _mean(id: String) -> Array:
	var hp := float((load(StageSim.hero_of(load("res://data/stages/%s.tres" % id))) as HeroData).max_hp)
	var t := 0.0
	var d := 0.0
	for s in MEAN_SEEDS:
		var r: Dictionary = await _run(id, s, false)
		t += _wave_time(r) - maxf(r["mid_time"], 0.0) if r["boss"] else StageSim.LIMIT
		d += r["damage"] / hp
	return [t / MEAN_SEEDS.size(), d / MEAN_SEEDS.size()]


## 길이는 1~4물결이 끝난 때까지 잰다: 한산은 배 옮기기로 6물결이지만 다른 세 전장은 4물결 구조라
## 한산도 같은 분량(1~4물결)만 견준다 (만주 84.1s가 한산 6물결 전체 131.7의 0.65 밑으로 떨어진 것은 분량 차이).
## 다른 세 전장도 구역 넘기(물결 6)를 받으면 COMPARE_WAVES를 빼고 r["time"] 전체 비교로 되돌린다.
## 받는 피해 몫은 나눌 수 없어 한산도 판 전체 (그래서 전장마다 기준이 따로다: SHARE_MAX).
## 물결이 4보다 적게 끝난 결과는 판 전체 시각을 쓴다: 이긴 판이면 물결이 4보다 적은 무대뿐이고,
## 물결 수가 데이터와 다르면 test_every_stage_reaches_the_boss_without_stalling이 잡는다.
const COMPARE_WAVES := 4


static func _wave_time(r: Dictionary) -> float:
	var c: Array = r["cleared"]
	return float(c[COMPARE_WAVES - 1]) if c.size() >= COMPARE_WAVES else float(r["time"])


func test_same_seed_same_run() -> void:
	var a: Dictionary = await _run("manchuria_395", 23)
	_runs.clear()
	var b: Dictionary = await _run("manchuria_395", 23)
	assert_str(StageSim.stage_line("x", a)).is_equal(StageSim.stage_line("x", b))


## 한산 순신 판도 같은 씨앗 = 같은 판: 멈춤(GameTime)·칼 박힘(BladeBite)이 실제 시각을 쓰면 기계 속도에 따라 갈렸다
## (같은 실행 안에서 씨앗 11이 이김·짐·이김). 시뮬레이션은 GameTime.clock에 판 시각을 넣는다.
func test_same_seed_same_run_with_hit_stops() -> void:
	var a: Dictionary = await _run("hansan_1592", 11)
	_runs.clear()
	var b: Dictionary = await _run("hansan_1592", 11)
	assert_str(StageSim.stage_line("x", a)).is_equal(StageSim.stage_line("x", b))
	GameTime.clock = func() -> int: return 1000
	GameTime.stop_world(get_tree(), 0.5, 0.05, 0.0, true)  # 12-18부터 영웅 타격 stop은 맞은 적만 멈춤 — 화면 멈춤은 stop_world
	assert_bool(GameTime.is_stopped()).is_true()
	GameTime.clock = func() -> int: return 1600
	assert_bool(GameTime.is_stopped()).is_false()  # 실제 시각이 아니라 넣은 시각으로 풀린다
	GameTime.clock = Callable()
	GameTime.reset()
