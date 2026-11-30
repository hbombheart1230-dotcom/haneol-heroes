extends GdUnitTestSuite
## 물결 3·4 다듬기 (사용자 2026-12-01 "추천대로 전부", 서툰 봇이 물결 3·4에서 쓰러지던 것 — 수치 그대로):
##   4물결을 둘로 (절반씩, 사이에 숨 고르기·회복) → 물결 일곱, 둘째 구역 물결 셋
##   3물결 중간 우두머리 무리는 둘이 먼저, 부르는 쪽은 둘의 남은 체력 합이 절반 아래일 때 (WaveData.elite_late)

const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]


func test_every_stage_has_seven_waves_and_three_in_zone_two() -> void:
	for id in STAGES:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		assert_int(st.waves.waves.size()).override_failure_message(id).is_equal(7)
		assert_int(st.zones[1].waves).override_failure_message(id).is_equal(3)
		var a: WaveData = st.waves.waves[3]
		var b: WaveData = st.waves.waves[4]
		assert_int(absi(a.enemies.size() - b.enemies.size())).override_failure_message(id).is_less_equal(1)


func test_wave3_group_two_first_then_the_caller() -> void:
	for id in STAGES:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		var w: WaveData = st.waves.waves[2]
		assert_int(w.elite_group.size()).override_failure_message(id).is_equal(2)
		assert_int(w.elite_late.size()).override_failure_message(id).is_equal(1)
		assert_float(w.elite_late_hp).is_equal(0.5)
