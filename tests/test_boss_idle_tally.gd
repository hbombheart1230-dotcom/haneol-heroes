extends GdUnitTestSuite
## 대장 빈 시간 셈 (BossIdleTally, 메인 12-14): 칠 수 있는데 예고를 안 한 시간·이어진 횟수·거리 띠·이유. 읽기만 하는 도구라 칸을 손으로 움직인다.

const Rig := preload("res://tests/boss_check_windows_rig.gd")

var rig: Rig
var _clock_before: Callable


func before_test() -> void:
	_clock_before = EnemyAttack.clock
	rig = Rig.new()
	rig.setup(self)


func after_test() -> void:
	EnemyAttack.clock = _clock_before
	Rig.teardown()


func test_band_edges() -> void:
	assert_str(BossIdleTally.band_of(219.0)).is_equal("near")
	assert_str(BossIdleTally.band_of(220.0)).is_equal("mid")
	assert_str(BossIdleTally.band_of(850.0)).is_equal("mid")
	assert_str(BossIdleTally.band_of(851.0)).is_equal("far")


## 영웅이 어느 수도 안 닿게 멀면: 빈 시간, far 띠, range_none, 고른 수가 stuck에. 쉬는 틱이 끼면 한 번으로 닫힌다.
func test_far_hero_is_idle_out_of_range() -> void:
	var b := rig.boss()
	rig.player.global_position = b.global_position + Vector2(0, 5000)
	var t := BossIdleTally.new()
	t.tick(b, 0.3, rig.player)
	t.tick(b, 0.3, rig.player)
	b.attack._cooldown = 1.0  # 쉬는 중 = 빈 시간 아님
	t.tick(b, 0.3, rig.player)
	b.attack._cooldown = 0.0
	t.tick(b, 0.2, rig.player)  # 0.5초 못 되는 두 번째 토막
	var s := t.summary()
	assert_float(s["idle_s"]).is_equal_approx(0.8, 0.001)
	assert_int(s["idle_n"]).is_equal(1)
	assert_float(s["max_s"]).is_equal_approx(0.6, 0.001)
	assert_float(s["fight_s"]).is_equal_approx(1.1, 0.001)
	assert_float(s["bands"]["far"]).is_equal_approx(0.8, 0.001)
	assert_float(s["reasons"]["range_none"]).is_equal_approx(0.8, 0.001)
	assert_float(s["stuck"][BossMoveTally.key_of(b.attack.data)]).is_equal_approx(0.8, 0.001)
	assert_str(t.line("sunsin")).starts_with("[boss-idle] sunsin waegun_commander idle_s=0.80 idle_n=1 ")


## 예고·기절·멈춤·이어치기 대기·영웅 죽음은 빈 시간이 아니다.
func test_busy_states_are_not_idle() -> void:
	var b := rig.boss()
	rig.player.global_position = b.global_position + Vector2(0, 5000)
	var t := BossIdleTally.new()
	b.attack.state = EnemyAttack.State.WINDUP
	t.tick(b, 0.5, rig.player)
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 1.0
	t.tick(b, 0.5, rig.player)
	b.attack.hold_left = 0.0
	b._stun_left = 1.0
	t.tick(b, 0.5, rig.player)
	b._stun_left = 0.0
	b.attack._chained = true
	t.tick(b, 0.5, rig.player)
	b.attack._chained = false
	rig.player.health.current = 0
	t.tick(b, 0.5, rig.player)
	assert_float(t.summary()["idle_s"]).is_equal(0.0)
	assert_float(t.summary()["fight_s"]).is_equal_approx(2.5, 0.001)


## 안 닿는 이유 나눔: 닿는 수가 없다 / 닿는 수가 다시 쓰기 기다림 / 같은 종류 연속 금지 / 다시 고르면 풀림.
func test_range_reasons() -> void:
	var near := EnemyAttackData.new()
	near.kind = EnemyAttackData.Kind.SLAM
	near.trigger_range = 100.0
	near.move_name = "가까이"
	var mid := EnemyAttackData.new()
	mid.kind = EnemyAttackData.Kind.SHOOT
	mid.trigger_range = 600.0
	mid.min_range = 200.0
	mid.reuse_after = 10.0
	mid.move_name = "가운데"
	var a := EnemyAttack.new(near)
	a.patterns = [near, mid]
	a.age = 5.0
	assert_str(BossIdleTally._range_reason(a, 900.0)).is_equal("range_none")
	assert_str(BossIdleTally._range_reason(a, 150.0)).is_equal("range_none")  # mid는 min_range 안쪽
	assert_str(BossIdleTally._range_reason(a, 300.0)).is_equal("range_pick")
	a.used_at["가운데"] = 1.0
	assert_str(BossIdleTally._range_reason(a, 300.0)).is_equal("range_reuse")
	a.used_at.clear()
	a.last_kind = BossPatternPicker.shape_of(mid)
	assert_str(BossIdleTally._range_reason(a, 300.0)).is_equal("range_kind")
