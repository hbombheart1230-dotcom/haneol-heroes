extends GdUnitTestSuite
## 2장 정예 고유 장치 (적 다양화 2묶음 12-08, 계획 §4): 대마도 낭인 '발도 일섬' (길고 가는 직선 베기, 예고 긴 편·뒤 빈틈 김),
## 노량 철갑 '앞은 막고 도는 게 느림' (정면 막기 + 느린 돌기 — 등 뒤를 잡아야, 칠 때는 방패를 내림). 보통부터.

const RONIN := preload("res://data/enemies/tsushima_ronin.tres")
const IRONCLAD := preload("res://data/enemies/noryang_ironclad.tres")


func _iai() -> EnemyAttackData:
	for a: EnemyAttackData in RONIN.patterns:
		if a.draw_name == "발도 일섬":
			return a
	return null


func test_ronin_iai_in_every_phase() -> void:
	var a := _iai()
	assert_object(a).is_not_null()
	assert_int(a.kind).is_equal(EnemyAttackData.Kind.THRUST)
	assert_float(a.length).is_greater(a.width * 8.0)  # 길고 가늘다
	assert_float(a.windup).is_greater_equal(1.0)
	assert_float(a.recovery).is_greater_equal(1.2)  # 휘두른 뒤 빈틈
	for ph: BossPhaseData in RONIN.phases:
		if not ph.patterns.is_empty():
			assert_bool(ph.patterns.has(a)).is_true()


func test_ironclad_front_guard_and_slow_turn() -> void:
	var b := IRONCLAD.behaviour
	assert_float(b.front_guard_deg).is_greater(90.0)
	assert_float(b.front_guard_mult).is_less(0.5)
	assert_bool(b.guard_opens_on_attack).is_true()
	assert_float(b.turn_rate_deg).is_between(30.0, 120.0)
