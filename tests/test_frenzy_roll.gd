extends GdUnitTestSuite
## 광폭 시작 뽑기·채우기 (FrenzyRoll) + 광폭 후 빠르기 (BossSpeedAfter), 사용자 12-20
## "광폭은 10 20 30 40 50 에 골고루 시작하고 50까지 채워주는걸로… 광폭전 보통 광폭후 아주 빠르게".

const SHIMAZU := preload("res://data/enemies/noryang_shimazu.tres")
const NOW := preload("res://data/enemies/waki/mode_now.tres")
const FAST := preload("res://data/enemies/waki/mode_fast.tres")
const VFAST := preload("res://data/enemies/waki/mode_vfast.tres")


func after_test() -> void:
	FrenzyRoll.override = null
	BossSpeed.set_override = null


func _set(pre: BossModeData, post: BossModeData) -> BossSpeedSet:
	var s := BossSpeedSet.new()
	s.levels = [NOW, FAST, VFAST]
	s.pick = pre
	s.pick_after = post
	s.toggle_id = &""
	s.toggle_after = &""
	return s


func test_data_defaults() -> void:
	var d := FrenzyRoll.data()
	assert_bool(d.on).is_true()
	assert_array(Array(d.starts)).is_equal([0.1, 0.2, 0.3, 0.4, 0.5])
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


func test_shift_moves_by_marks() -> void:
	var f := EnemyAttackData.new()
	f.windup = 0.5
	var a := EnemyAttackData.new()
	a.windup = 1.0
	a.recovery = 0.6
	a.cooldown = 3.0  # 단계 배율 등으로 표시 때(2.0)와 다름 → 비율로 옮김
	a.late_hold = 0.3
	a.frame_hp_frac = 0.2
	a.follow_up = f
	a.set_meta(BossSpeedAfter.PRE, {"w": 1.0, "r": 0.6, "c": 2.0, "l": 0.3, "f": 0.2})
	a.set_meta(BossSpeedAfter.POST, {"w": 0.8, "r": 0.3, "c": 1.5, "l": 0.0, "f": 0.12})
	f.set_meta(BossSpeedAfter.PRE, {"w": 0.5, "r": 0.3, "c": 2.5, "l": 0.0, "f": 0.0})
	f.set_meta(BossSpeedAfter.POST, {"w": 0.45, "r": 0.3, "c": 2.5, "l": 0.0, "f": 0.0})
	var b := BossSpeedAfter.shift(a)
	assert_object(b).is_not_same(a)
	assert_float(b.windup).is_equal_approx(0.8, 0.0001)
	assert_float(b.recovery).is_equal_approx(0.3, 0.0001)
	assert_float(b.cooldown).is_equal_approx(2.25, 0.0001)
	assert_float(b.late_hold).is_equal_approx(0.0, 0.0001)
	assert_float(b.frame_hp_frac).is_equal_approx(0.12, 0.0001)
	assert_float(b.follow_up.windup).is_equal_approx(0.45, 0.0001)
	assert_bool(b.has_meta(BossSpeedAfter.POST)).is_false()  # 두 번 옮기지 않게
	assert_object(BossSpeedAfter.shift(b)).is_same(b)
	assert_float(a.windup).is_equal(1.0)  # 원래 것은 그대로


func test_apply_pre_now_post_vfast_matches_vfast() -> void:
	BossSpeed.set_override = _set(NOW, VFAST)
	var c := BossSpeed.apply(SHIMAZU)
	assert_object(c).is_not_same(SHIMAZU)
	assert_float(c.move_speed).is_equal_approx(SHIMAZU.move_speed, 0.001)  # 광폭 전 보통
	assert_float(float(c.get_meta(BossSpeedAfter.MOVE))).is_equal_approx(VFAST.speed_mult / NOW.speed_mult, 0.001)
	var v := BossSpeed.with_speed(SHIMAZU, VFAST)
	var after := BossSpeedAfter.list_for(c.patterns)
	assert_int(after.size()).is_equal(v.patterns.size())
	for i in after.size():
		var x: EnemyAttackData = after[i]
		var y: EnemyAttackData = v.patterns[i]
		assert_float(c.patterns[i].windup).is_equal_approx(SHIMAZU.patterns[i].windup, 0.0001)  # 광폭 전은 원래대로
		assert_float(x.windup).is_equal_approx(y.windup, 0.0001)
		assert_float(x.cooldown).is_equal_approx(y.cooldown, 0.0001)
		assert_float(x.recovery).is_equal_approx(y.recovery, 0.0001)
		assert_float(x.late_hold).is_equal_approx(y.late_hold, 0.0001)
	assert_bool(SHIMAZU.patterns[0].has_meta(BossSpeedAfter.POST)).is_false()  # 원본 .tres는 그대로


func test_same_before_after_no_marks() -> void:
	BossSpeed.set_override = _set(VFAST, VFAST)
	var c := BossSpeed.apply(SHIMAZU)
	assert_bool(c.has_meta(BossSpeedAfter.MOVE)).is_false()
	for a in c.patterns:
		assert_bool(a.has_meta(BossSpeedAfter.POST)).is_false()
