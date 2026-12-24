extends GdUnitTestSuite
## 만주 들불이 판을 얼마나 바꾸나 (tests/hazard_runs.gd): 장치 없음 ↔ 들불, 같은 씨앗. 로그 [hazard-sim].
## 봇은 불을 피하지 않는다 (불 위에 서 있어도 싸운다 = 영웅이 가장 많이 타는 쪽).
## 짝 재기(전·후 견주기)는 한 프로세스에 한 판이 규칙: 앞 판이 뒤 판에 남기는 것이 있어, 같은 씨앗도 묶음 속과 혼자 돌린 값이 다를 수 있다.

const STAGE := "manchuria_395"
const SEEDS := [11, 23, 37]
## 들불 판에서 맞은 피해 몫 (재는 법은 HazardRuns). 씨앗 열둘 평균 순신 0.31 · 광개토 0.75 · 세종 0.37 · 사임당 0.63 (그중 불은 0.04~0.14).
const SHARE_MAX := {"yi_sun_sin": 1.05, "gwanggaeto": 1.4, "sejong": 0.85, "shin_saimdang": 1.25}
## 불 한 틱에 깎이는 몫 (잰 값 0.02): 불은 맞은 합의 일부라 두 배가 되어도 합으로는 안 보인다.
const TICK_MAX := 0.03


## 장치 시험은 봇 4번 기 모으기를 끄고 잰다: 장치가 판을 망치는지를 보는 시험이라, 봇 버릇 변화가 섞이면 원인을 못 가린다
## (메인 2026-12-01, B6 v2: 켜면 순신 만주 불 씨앗 23이 적에게 쓰러짐 — 불 1틱). 띠·우두머리 균형 시험은 켬 그대로.
func before() -> void:
	SimCharge.ENABLED = false
	HazardRuns.start_suite()


func after() -> void:
	SimCharge.ENABLED = OS.get_environment("HH_CHARGE_AI") != "0"


func after_test() -> void:
	BossSim.reset_globals()


func _three(hero: String, hz: bool) -> Array:
	var out := []
	for s in SEEDS:
		out.append(await HazardRuns.run(self, STAGE, hero, s, hz))
	return out


func _line(name: String, rs: Array) -> String:
	return "%s %.1fs %.2f (붙은 칸 %.0f, 꺼진 칸 %.0f, 불씨 %.1f, 적 탄 틱 %.0f, 영웅 탄 틱 %.1f)" % [name,
		HazardRuns.mean(rs, "time"), HazardRuns.mean(rs, "share"), HazardRuns.mean(rs, "fire_ignited"),
		HazardRuns.mean(rs, "fire_doused"), HazardRuns.mean(rs, "fire_embers"), HazardRuns.mean(rs, "fire_enemy_ticks"),
		HazardRuns.mean(rs, "fire_hero_ticks")]


func _check(hero: String, off: Array, on: Array, slack: float) -> void:
	print("[hazard-sim] %s 만주 평균: %s / %s" % [hero, _line("없음", off), _line("들불", on)])
	# 셋 중 둘 이상 우두머리 도달 (예전 3/3): 메인 결정 2026-12-06 — 결정 7(2026-12-02 '집 영웅도 셋 중 둘', test_cover_sim)과 같은 기준.
	# 광개토 체력 110·손맛 v3 뒤 씨앗 37 들불 판이 적에게 짐 (받은 110 중 불은 6, run 47555203443). 평균 시간·피해 몫은 그대로.
	var reached := 0
	for r: Dictionary in on:
		reached += int(bool(r["boss"]))
	assert_int(reached).override_failure_message("%s 들불 우두머리 %d/3" % [hero, reached]).is_greater_equal(2)
	# 시간은 들불 있음·없음 둘 다 우두머리에 닿은 씨앗끼리만 (메인 2026-12-07 (가)): 없음 판이 일찍 지면(씨앗 37 62초 LOSE,
	# run 47584380133) 없음 평균이 짧아져 들불 탓이 아닌 실패가 났다. 잣대 ×slack 그대로.
	_assert_paired_time(hero, off, on, slack)
	_check_share(hero, on)


func _check_share(hero: String, on: Array) -> void:
	var share := HazardRuns.mean(on, "share")
	assert_float(share).override_failure_message("%s 들불 맞은 몫 %.2f" % [hero, share]).is_less(SHARE_MAX[hero])
	for r: Dictionary in on:
		if r["hz_ticks"] > 0:
			var tick := float(r["hz_taken"]) / float(r["hz_ticks"]) / float(r["hp"])
			assert_float(tick).override_failure_message("%s 불 한 틱에 체력의 %.3f" % [hero, tick]).is_less(TICK_MAX)


func test_gwanggaeto_home_with_fire() -> void:
	_check("gwanggaeto", await _three("gwanggaeto", false), await _three("gwanggaeto", true), 1.1)


func test_sun_sin_expedition_with_fire() -> void:
	_check("yi_sun_sin", await _three("yi_sun_sin", false), await _three("yi_sun_sin", true), 1.2)


func test_other_heroes_on_manchuria_with_fire() -> void:
	# 씨앗 하나 → 셋 평균 (메인 결정 2026-12-02 7번 '받아들임', 잣대를 바꿈): 씨앗 하나로는 사임당 만주 불이 221.8/174.2 = ×1.27
	# (46833247101)처럼 한 판 흔들림이 판정을 정했다. 원정은 셋 중 둘 이상 우두머리 도달·평균 피해 몫 SHARE_MAX 아래·평균 시간 ×1.2 안.
	for hero in ["sejong", "shin_saimdang"]:
		var off: Array = []
		var on: Array = []
		for s in SEEDS:
			off.append(await HazardRuns.run(self, STAGE, hero, s, false))
			on.append(await HazardRuns.run(self, STAGE, hero, s, true))
		assert_int(on.filter(func(r: Dictionary) -> bool: return r["boss"]).size()).override_failure_message(hero).is_greater_equal(2)
		_check_share(hero, on)
		_assert_paired_time(hero, off, on, 1.2)  # 둘 다 우두머리 닿은 씨앗끼리 (메인 12-07 (가), 위와 같음)


## 들불 있음·없음 둘 다 우두머리에 닿은 씨앗끼리만 평균 시간 비교 (off[i]·on[i]는 같은 씨앗). 하나도 없으면 바탕 판이 깨진 것이라 실패.
func _assert_paired_time(hero: String, off: Array, on: Array, slack: float) -> void:
	var pair_off: Array = []
	var pair_on: Array = []
	for i in mini(off.size(), on.size()):
		if bool(off[i]["boss"]) and bool(on[i]["boss"]):
			pair_off.append(off[i])
			pair_on.append(on[i])
	assert_int(pair_off.size()).override_failure_message("%s 둘 다 우두머리 닿은 씨앗 없음" % hero).is_greater_equal(1)
	assert_float(HazardRuns.mean(pair_on, "time")).override_failure_message(hero).is_less_equal(HazardRuns.mean(pair_off, "time") * slack)

## 앞 시험들의 판을 합쳐 본다: 늘 마지막에 둔다.
func test_zz_enemy_hits_are_not_too_heavy() -> void:
	HazardRuns.check_hits(self)
