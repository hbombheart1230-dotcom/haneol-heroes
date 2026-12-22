extends GdUnitTestSuite
## 광폭 시작 뽑기·채우기 (FrenzyRoll), 사용자 12-20 "광폭은 10 20 30 40 50 에 골고루 시작하고 50까지 채워주는걸로"
## + 12-22 총량 고정 (최대 체력 × 1/(1.5 − s))·문턱 멈춤·광폭 기다림 바닥.

const SHIMAZU := preload("res://data/enemies/noryang_shimazu.tres")


func after_test() -> void:
	FrenzyRoll.override = null


func test_data_defaults() -> void:
	var d := FrenzyRoll.data()
	assert_bool(d.on).is_true()
	var want := [0.1, 0.2, 0.3, 0.4, 0.5]
	assert_int(d.starts.size()).is_equal(want.size())
	for i in want.size():
		assert_float(d.starts[i]).is_equal_approx(want[i], 0.0001)
	assert_float(d.refill_to).is_equal_approx(0.5, 0.0001)


func test_pick_is_even_over_keys() -> void:
	var starts := FrenzyRoll.data().starts
	var n := {}
	for k in 1000:
		var v := FrenzyRoll.pick(starts, hash([k, "boss", 7]))
		n[v] = int(n.get(v, 0)) + 1
	assert_int(n.size()).is_equal(5)
	for v in n:
		assert_int(int(n[v])).is_between(150, 250)


func test_pick_same_key_same_line() -> void:
	var starts := FrenzyRoll.data().starts
	assert_float(FrenzyRoll.pick(starts, 12345)).is_equal(FrenzyRoll.pick(starts, 12345))


func test_refill_rate_to_half_or_none() -> void:
	assert_float(FrenzyRoll.per_s(200.0, 1000.0, 0.5, 7.0)).is_equal_approx(300.0 / 7.0, 0.001)
	assert_float(FrenzyRoll.per_s(600.0, 1000.0, 0.5, 7.0)).is_equal(0.0)  # 이미 50% 넘음: 안 채움
	assert_float(FrenzyRoll.per_s(100.0, 1000.0, 0.5, 0.0)).is_equal(0.0)


func test_only_bosses_and_switch_off() -> void:
	var boss := auto_free(Enemy.new()) as Enemy
	boss.data = SHIMAZU
	var mook := auto_free(Enemy.new()) as Enemy
	mook.data = EnemyData.new()
	assert_bool(FrenzyRoll.applies(boss)).is_true()
	assert_bool(FrenzyRoll.applies(mook)).is_false()
	var off := FrenzyRollData.new()
	off.on = false
	FrenzyRoll.override = off
	assert_bool(FrenzyRoll.applies(boss)).is_false()


func test_line_drawn_once_from_starts() -> void:
	var boss := auto_free(Enemy.new()) as Enemy
	boss.data = SHIMAZU
	boss.ai_seed = 3
	var v := FrenzyRoll.line(boss)
	assert_bool(Array(FrenzyRoll.data().starts).has(v)).is_true()
	boss.ai_seed = 4  # 붙여 둔 값을 다시 쓴다 (싸움 안에서 고정)
	assert_float(FrenzyRoll.line(boss)).is_equal(v)


## 깎을 총량 = 최대 × ((1 − s) + 0.5) 가 시점마다 50% 시작(1.0 × 1.0)과 같다.
func test_total_fixed_over_starts() -> void:
	var want := {0.5: 1.0, 0.4: 0.909, 0.3: 0.833, 0.2: 0.769, 0.1: 0.714}
	for s in want:
		var k := FrenzyRoll.hp_scale(s, 0.5)
		assert_float(k).is_equal_approx(want[s], 0.001)
		assert_float(k * ((1.0 - s) + 0.5)).is_equal_approx(1.0, 0.0001)


func _boss(line: float) -> Enemy:
	var b := auto_free(Enemy.new()) as Enemy
	b.data = SHIMAZU
	b.set_meta(FrenzyRoll.LINE, line)
	b.health = auto_free(Health.new()) as Health
	b.health.max = 1000
	b.health.current = 1000
	return b


func test_setup_scales_hp_and_blocks_kill() -> void:
	var b := _boss(0.1)
	FrenzyRoll.setup(b)
	assert_int(b.health.max).is_equal(714)
	assert_int(b.health.current).is_equal(714)
	assert_bool(b.health.killable).is_false()


func test_hold_stops_at_line_before_frenzy() -> void:
	var b := _boss(0.3)
	b.health.killable = false
	b.health.current = 120  # 큰 한 방이 문턱(300) 아래로
	FrenzyRoll.hold(b)
	assert_int(b.health.current).is_equal(FrenzyRoll.floor_hp(0.3, 1000))
	assert_float(b.health.percent()).is_less_equal(0.3)  # 그 자리에서 광폭 문턱 (≤ line)
	b.set_meta(BossFrenzy.META, true)  # 광폭 뒤엔 멈춤 없음
	b.health.current = 120
	FrenzyRoll.hold(b)
	assert_int(b.health.current).is_equal(120)


func test_on_frenzy_makes_killable() -> void:
	var b := _boss(0.2)
	b.health.killable = false
	FrenzyRoll.on_frenzy(b)
	assert_bool(b.health.killable).is_true()


func test_lines_deterministic_per_key() -> void:
	var starts := FrenzyRoll.data().starts
	for k in 50:
		assert_float(FrenzyRoll.pick(starts, hash(["noryang_shimazu", k, 11]))).is_equal(FrenzyRoll.pick(starts, hash(["noryang_shimazu", k, 11])))


## 광폭 기다림 바닥: 단계 기다림 × 광폭 곱 ≥ 0.45 (보통 0.62 그대로, 아주 빠르게 0.66 → 0.68).
func test_wait_floor() -> void:
	var lv := BossSpeedData.new()
	assert_float(BossFrenzy.wait_mult(0.62, 0.45, null)).is_equal_approx(0.62, 0.0001)
	lv.gap_mult = 1.0
	assert_float(BossFrenzy.wait_mult(0.62, 0.45, lv)).is_equal_approx(0.62, 0.0001)
	lv.gap_mult = 0.66
	assert_float(BossFrenzy.wait_mult(0.62, 0.45, lv) * 0.66).is_equal_approx(0.45, 0.0001)
