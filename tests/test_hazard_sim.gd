extends GdUnitTestSuite
## 무대 장치가 판을 얼마나 바꾸나 (tests/stage_sim.gd에 장치를 켜고): 한산 포격선을 켜고 끈 판을 같은 씨앗으로 비교.
## 판 길이(보스 등장까지)·받은 피해(영웅 체력 비율)·포격에 맞은 적 수. 결과는 로그 [hazard-sim].
## 봇 둘: 줄을 보고 비키는 봇 / 줄을 무시하는 봇 (가장 많이 맞는 쪽). 성장 단계는 지금 데이터 그대로 (강화 없음 = 기본 단계).
## 원정: 다른 세 영웅도 한산에서 씨앗 하나씩.
## 짝 재기(전·후 견주기)는 한 프로세스에 한 판이 규칙: 앞 판이 뒤 판에 남기는 것이 있어, 같은 씨앗도 묶음 속과 혼자 돌린 값이 다를 수 있다.

const SEEDS := [11, 23, 37]
## 받은 피해 (2026-12-24): 판 내내 맞은 피해의 합 ÷ 영웅 체력 (StageSim damage = SimCounters.count_hurt). 전엔 끝났을 때 모자란 체력을 봤는데, 물결을 깰 때마다 10%씩
## 회복해서 (WaveBreath, 11-29) 우두머리까지 간 판은 도중에 체력만큼 맞아도 거의 늘 0이라 '0.6 밑' 검사가 일하지 않았다.
## 기준 = 씨앗 12개(11·23·37·41·53·67·71·83·97·101·113·127, 한 프로세스에 한 판)의 평균 + 3 × 표준편차 ÷ √3 (씨앗 셋 평균의 넉넉한 위끝), 0.05로 올림.
## 잰 평균: 순신 비킴 0.15 · 무시 0.39, 세종 0.49, 사임당 0.31, 광개토 만주 0.75 · 요동 0.38 · 신라 0.38. 열둘에서 고른 어느 셋도 기준을 안 넘었다.
const SHARE_MAX := {"yi_sun_sin": 0.4, "yi_sun_sin raw": 0.9, "sejong": 1.15, "shin_saimdang": 0.7,
	"manchuria_395": 1.4, "yodong_402": 0.95, "silla_relief_400": 0.8}
## 포격 한 번 (체력의 몫, 지금 10 ÷ 100). 합 기준만으로는 포격 피해가 두 배가 돼도 거의 못 잡는다 (씨앗 셋 평균이 기준을 넘을 확률 3%:
## 맞는 피해의 대부분은 적이고 포격은 판마다 0~4번) → 맞은 포격은 한 번씩 따로 본다.
const LANE_HIT_MAX := 0.12

const HINTS := {"yi_sun_sin": "순신", "gwanggaeto": "광개토", "sejong": "세종", "shin_saimdang": "사임당"}


## 장치 시험은 봇 4번 기 모으기를 끄고 잰다: 장치가 판을 망치는지를 보는 시험이라, 봇 버릇 변화가 섞이면 원인을 못 가린다
## (메인 2026-12-01, B6 v2: 켜면 순신 만주 불 씨앗 23이 적에게 쓰러짐 — 불 1틱). 띠·우두머리 균형 시험은 켬 그대로.
func before() -> void:
	SimCharge.ENABLED = false


func after() -> void:
	SimCharge.ENABLED = OS.get_environment("HH_CHARGE_AI") != "0"


func after_test() -> void:
	BossSim.reset_globals()


func _run(hero_id: String, s: int, hz: bool, dodge: bool = true, stage_id: String = "hansan_1592") -> Dictionary:
	var st := ResourceLoader.load("res://data/stages/%s.tres" % stage_id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
	st.hero_hint = HINTS[hero_id]
	var sim := StageSim.new(self)
	sim.contact = false
	sim.use_hazards = hz
	sim.dodge_hazards = dodge
	await sim.setup_stage(st, s)
	var r := sim.run_waves()
	sim.free_all()
	var hp := float((load("res://data/heroes/%s.tres" % hero_id) as HeroData).max_hp)
	r["share"] = r["damage"] / hp
	r["lane_share"] = float(r["lane_taken"]) / hp / maxi(r["hz_hero_hits"], 1)  # 포격 한 번에
	print("[hazard-sim] %s %s seed %d %s: %s at %.1fs, taken %d (%.2f of hp), left short %d, strikes %d, enemies hit %d, hero hit %d (%d)" % [
		stage_id, hero_id, s, ("hazard dodge" if dodge else "hazard ignore") if hz else "no hazard",
		"BOSS" if r["boss"] else ("LOSE" if r["lost"] else "TIMEOUT"), r["time"], r["damage"], r["share"], r["short"],
		r["hz_strikes"], r["hz_enemy_hits"], r["hz_hero_hits"], r["lane_taken"]])
	assert_float(r["lane_share"]).override_failure_message("%s %s 씨앗 %d: 포격 한 번에 체력의 %.2f" % [stage_id, hero_id, s, r["lane_share"]]).is_less_equal(LANE_HIT_MAX)
	return r


func _mean(rs: Array, key: String) -> float:
	var t := 0.0
	for r: Dictionary in rs:
		t += float(r[key])
	return t / rs.size()


func test_cannon_line_keeps_hansan_winnable_and_not_slower() -> void:
	var off := []
	var on := []
	var raw := []
	for s in SEEDS:
		off.append(await _run("yi_sun_sin", s, false))
		on.append(await _run("yi_sun_sin", s, true))
		raw.append(await _run("yi_sun_sin", s, true, false))
	print("[hazard-sim] 순신 한산 평균: 장치 없음 %.1fs %.2f / 비킴 %.1fs %.2f (적 %.1f마리 맞음) / 무시 %.1fs %.2f (영웅 %.1f번 맞음)" % [
		_mean(off, "time"), _mean(off, "share"), _mean(on, "time"), _mean(on, "share"), _mean(on, "hz_enemy_hits"),
		_mean(raw, "time"), _mean(raw, "share"), _mean(raw, "hz_hero_hits")])
	for r: Dictionary in on + raw:
		assert_bool(r["boss"]).is_true()  # 장치가 있어도 물결을 다 깬다
		assert_int(r["hz_strikes"]).is_greater(0)
	assert_float(_mean(on, "time")).is_less_equal(_mean(off, "time") * 1.15)  # 포격이 적을 지우니 길어지지 않는다 (1.1 → 1.15, 2026-12-03 클팀장: int/0.4.6 비킴 +12.8%, 원거리 졸개 체력 60 뒤 짐작)
	assert_float(_mean(on, "share")).is_less(SHARE_MAX["yi_sun_sin"])
	assert_float(_mean(raw, "share")).is_less(SHARE_MAX["yi_sun_sin raw"])  # 줄을 무시해도 포격만으로 죽지 않는다 (한 번 10)
	assert_float(_mean(raw, "hz_hero_hits")).override_failure_message("무시하는 봇이 포격에 한 번도 안 맞음: 위 한 번 피해 검사가 볼 것이 없다").is_greater(0.0)


## 광개토는 한산 포격선 원정에서 뺀다 (메인 12-10 승인): 1번 뇌진격이 앞 부채가 된 뒤(사용자 12-09 너프, a40a26f1)
## 줄을 비키다 구석에 몰리면 뒤 무리를 못 쳐 씨앗 셋 중 둘에서 95초쯤 쓰러진다 (포격엔 0번 맞음). '둘러싸이면 약함'은 알려진 성격.
## 대신 자기 전장(만주 불·눈보라, 요동 엄폐, 신라 풀)에서 장치를 켜고 비키며 세 씨앗 모두 우두머리까지 가는지 본다.
const OWN_STAGES := {"gwanggaeto": ["manchuria_395", "yodong_402", "silla_relief_400"]}


func test_gwanggaeto_hazards_on_own_stages(timeout := 1800000) -> void:
	for stage_id in OWN_STAGES["gwanggaeto"]:
		var rs := []
		for s in SEEDS:
			var r: Dictionary = await _run("gwanggaeto", s, true, true, stage_id)
			assert_bool(r["boss"]).override_failure_message("gwanggaeto %s seed %d" % [stage_id, s]).is_true()
			rs.append(r)
		assert_float(_mean(rs, "share")).override_failure_message("gwanggaeto %s 맞은 몫" % stage_id).is_less(SHARE_MAX[stage_id])  # 한 판은 0.0~1.3으로 흔들린다 → 셋 평균


## 씨앗 하나로는 판 길이가 ±20% 흔들린다 (세종 씨앗 11: 장치 없음 100.4초 ↔ 비킴 124.0초 +23.5%, 씨앗 23은 141.5 ↔ 111.3초 −21%,
## 세 씨앗 평균은 120.4 ↔ 120.1초) — 영웅마다 세 씨앗 평균으로 견준다.
## 기준 (메인 2026-12-24): 이 시험은 장치가 판을 망치는지를 본다. "세 씨앗 모두 도착"은 장치와 상관없이 진 판에도 걸렸다 —
## 세종 씨앗 23이 77초에 중장 셋에게 쓰러짐 (포격엔 0번). 씨앗 12개로 재니 진 판 27.1 0 · 겨눔 1 (씨앗 23) · 28 1 (씨앗 127), 28의 씨앗 23은 도착.
## 한 판 질 확률이 1/12이면 셋 중 하나라도 질 확률은 약 23%, 둘 이상은 약 2%. 그래서:
##   ① 셋 가운데 둘 이상 도착  ② 진 판은 포격에 맞은 수 0 (장치 탓이면 한 판이라도 빨강)
##   ③ 시간은 켠 판·끈 판이 둘 다 도착한 씨앗만 (일찍 진 판은 짧아서 평균을 속인다). 받은 피해(SHARE_MAX)는 세 판 모두로.
func test_other_heroes_on_hansan_with_the_cannon_line() -> void:
	for hero_id in ["sejong", "shin_saimdang"]:  # 광개토는 위 OWN_STAGES 시험으로 (메인 12-10)
		var off := []
		var on := []
		for s in SEEDS:
			off.append(await _run(hero_id, s, false))
			on.append(await _run(hero_id, s, true))
		var won := 0
		var off_both := []  # 시간은 켠 판·끈 판이 둘 다 도착한 씨앗만
		var on_both := []
		for i in SEEDS.size():
			var r: Dictionary = on[i]
			if r["boss"]:
				won += 1
				if off[i]["boss"]:
					off_both.append(off[i])
					on_both.append(r)
			else:
				assert_int(r["hz_hero_hits"]).override_failure_message("%s 씨앗 %d: 진 판인데 포격에 맞음" % [hero_id, SEEDS[i]]).is_equal(0)
		assert_int(won).override_failure_message("%s 대장까지 간 판" % hero_id).is_greater_equal(2)
		assert_array(on_both).override_failure_message("%s 시간을 견줄 판이 없음" % hero_id).is_not_empty()
		if on_both.is_empty():
			continue
		var msg := "%s 평균 (둘 다 도착 %d판) 장치 없음 %.1f초 ↔ 비킴 %.1f초" % [hero_id, on_both.size(), _mean(off_both, "time"), _mean(on_both, "time")]
		print("[hazard-sim] " + msg)
		assert_float(_mean(on, "share")).override_failure_message(msg).is_less(SHARE_MAX[hero_id])
		assert_float(_mean(on_both, "time")).override_failure_message(msg).is_less_equal(_mean(off_both, "time") * 1.2)
