extends GdUnitTestSuite
## 대장 결정타 (BossCommit, 12-14 와키자카 1단계): 예고 길이는 그대로, 닿는 거리·끌기·돌진이 빠르고 멀리,
## 사슬 끝 둘째 타 (보통 1 · 어려움 1 빠르게 · 지옥 2, 3연 베기는 보통 0), 스위치를 끄면 20.2 그대로.

const WAKI := "res://data/enemies/waegun_commander.tres"


var _was: bool


func before_test() -> void:
	_was = CommitSwitchData.get_default().enabled
	CommitSwitchData.get_default().enabled = true


func after_test() -> void:
	CommitSwitchData.get_default().enabled = _was


static func _waki() -> EnemyData:
	return ResourceLoader.load(WAKI, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData


static func _named(list: Array, n: String) -> EnemyAttackData:
	for a: EnemyAttackData in list:
		if a.move_name == n:
			return a
	return null


static func _chain(a: EnemyAttackData) -> Array:
	var out: Array = []
	var x := a
	while x and out.size() < 10:
		out.append(x)
		x = x.follow_up
	return out


func test_switch_off_keeps_data_same() -> void:
	var d := _waki()
	CommitSwitchData.get_default().enabled = false
	assert_object(BossCommit.apply(d, 0)).is_same(d)
	assert_float(BossCommit.swing_mult(d.patterns[0])).is_equal(1.0)


func test_unframed_boss_without_commit_unchanged() -> void:
	var other := load("res://tests/data/galohan_19_2e.tres") as EnemyData
	assert_object(BossCommit.apply(other, 2)).is_same(other)


func test_normal_hook_and_flag_get_one_quick_second_hit() -> void:
	var src := _waki()
	var c := BossCommit.apply(src, 0)
	assert_object(c).is_not_same(src)
	var hook := _named(c.patterns, "갈고리 당기기")
	var hsrc := _named(src.patterns, "갈고리 당기기")
	assert_float(hook.windup).is_equal(hsrc.windup)  # 예고는 그대로
	assert_float(hook.length).is_equal_approx(hsrc.length * 1.2, 0.01)
	assert_float(hook.pull_time).is_equal_approx(hsrc.pull_time * 0.6, 0.001)
	var hc := _chain(hook)
	assert_int(hc.size()).is_equal(2)
	var x: EnemyAttackData = hc[1]
	assert_int(x.kind).is_equal(EnemyAttackData.Kind.CONE)
	assert_float(x.windup).is_equal_approx(0.45, 0.001)
	assert_float(hook.follow_gap).is_equal_approx(0.35, 0.001)
	assert_float(hook.recovery).is_equal_approx(0.35, 0.001)  # 앞 타는 틈만큼만 서 있고
	assert_float(x.recovery).is_equal(hsrc.recovery)  # 때릴 틈(원래 회복)은 둘째 타 뒤로
	assert_float(x.cooldown).is_equal(hsrc.cooldown)
	assert_int(x.move_rank).is_equal(EnemyAttackData.MoveRank.NONE)
	var flag := _named(c.patterns, "군기 꽂기")
	var fx: EnemyAttackData = _chain(flag)[1]
	assert_int(fx.kind).is_equal(EnemyAttackData.Kind.CHARGE)  # 깃발은 멀리서: 빠른 돌진 베기
	assert_float(fx.charge_time).is_less(0.15)
	assert_object(_named(src.patterns, "갈고리 당기기").follow_up).is_null()  # 원본은 그대로


func test_combo_reach_up_extra_only_from_hard() -> void:
	var src := _waki()
	for lv in [0, 1, 2]:
		var c := BossCommit.apply(src, lv)
		var combo := _chain(c.patterns[0])
		var want: int = [3, 4, 5][lv]
		assert_int(combo.size()).override_failure_message("lv %d" % lv).is_equal(want)
		var s0: EnemyAttackData = src.patterns[0]
		assert_float((combo[0] as EnemyAttackData).radius).is_equal_approx(s0.radius * 1.2, 0.01)
		assert_float((combo[0] as EnemyAttackData).windup).is_equal(s0.windup)
	var hell := _chain(BossCommit.apply(src, 2).patterns[0])
	assert_float((hell[3] as EnemyAttackData).windup).is_equal_approx(0.35, 0.001)
	assert_float((hell[4] as EnemyAttackData).windup).is_equal_approx(0.35, 0.001)


func test_hell_hook_two_extras_and_same_copy_across_phases() -> void:
	var c := BossCommit.apply(_waki(), 2)
	assert_int(_chain(_named(c.patterns, "갈고리 당기기")).size()).is_equal(3)
	assert_object(c.phases[0].patterns[0]).is_same(c.patterns[0])  # 같은 공격은 같은 사본


func test_extra_windup_floor_and_gap_floor() -> void:
	var k := StrikeCommitData.new()
	k.extra_hit = EnemyAttackData.new()
	k.extra_windup_by_level = PackedFloat32Array([0.1])
	k.extra_gap_by_level = PackedFloat32Array([0.05])
	var a := EnemyAttackData.new()
	a.commit = k
	var e := EnemyData.new()
	e.patterns = [a] as Array[EnemyAttackData]
	var c := BossCommit.apply(e, 0)
	var x: EnemyAttackData = c.patterns[0].follow_up
	assert_float(x.windup).is_equal(BossCommit.MIN_EXTRA_WINDUP)
	assert_float(c.patterns[0].follow_gap).is_equal(BossLevels.MIN_FOLLOW_GAP)


func test_read_follow_chain_gets_no_extra() -> void:
	var k := StrikeCommitData.new()
	k.extra_hit = EnemyAttackData.new()
	var tail := EnemyAttackData.new()
	tail.commit = k
	var a := EnemyAttackData.new()
	a.follow_if_evaded = true
	a.follow_up = tail
	var e := EnemyData.new()
	e.patterns = [a] as Array[EnemyAttackData]
	var c := BossCommit.apply(e, 0)
	assert_object(c.patterns[0].follow_up.follow_up).is_null()


func test_levels_keep_commit_chain_and_skip_read_follow() -> void:
	var c := BossLevels.apply(_waki(), 0)
	var hook := _named(c.patterns, "갈고리 당기기")
	assert_object(hook.follow_up).is_not_null()
	assert_bool(hook.follow_if_evaded).is_false()


func test_swing_mult_reads_commit() -> void:
	var d := _waki()
	assert_float(BossCommit.swing_mult(d.patterns[0])).is_equal_approx(1.8, 0.001)
	var times := [0.0, 0.1, 0.2, 0.33, 0.53, 0.9]
	var slow := LiveAttackMotion.windup_index(times, 4, 0.9, 0.6, 1.0, 1.0)
	var fast := LiveAttackMotion.windup_index(times, 4, 0.9, 0.6, 1.0, 1.8)
	assert_float(fast).is_less(slow)  # 끝 무렵에도 아직 꼭대기 근처: 더 짧고 빠른 휘두름
