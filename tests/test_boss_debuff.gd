extends GdUnitTestSuite
## 대장 디버프 기술 공용 틀 (12-23, BossDebuff): 한 번에 하나만, 끝나면 버팀, 빠져나올 길이 있고, 예고는 난이도로 줄지 않는다.

const Rig := preload("res://tests/boss_check_windows_rig.gd")
const WAKI := preload("res://data/enemies/waegun_commander.tres")
const DT := 1.0 / 60.0

var rig: Rig


func before_test() -> void:
	rig = Rig.new()
	rig.setup(self)
	rig.player.move_speed = 380.0


func after_test() -> void:
	Rig.teardown()


func _chain() -> EnemyAttackData:
	for a: EnemyAttackData in WAKI.patterns:
		if a.debuff:
			return a
	return null


## 사슬이 영웅에게 걸린 대장 (친 직후처럼 경직).
func _caught(mode: int, at := Vector2(0, 460)) -> Enemy:
	rig.player.global_position = at
	var b := rig.boss(WAKI)
	b.difficulty_mode = mode
	var d := _chain()
	b.attack.data = d
	b.attack.aim_dir = Vector2.DOWN
	b.attack.state = EnemyAttack.State.RECOVER
	b.attack._timer = d.recovery
	b.attack._cooldown = d.follow_gap
	EnemyActions.control(b, d, rig.player)
	return b


func _step(b: Enemy) -> void:
	rig.now += DT
	BossDebuff.tick(b)
	rig.player.global_position += rig.player.compute_velocity(DT) * DT


func _hold(b: Enemy, walk := Vector2.ZERO) -> float:
	var t := 0.0
	rig.player.move_input = walk
	while BossDebuff.of(b) and t < 5.0:
		_step(b)
		t += DT
	return t


func test_chain_drags_as_far_as_the_data_says() -> void:
	for row: Array in [[0, 0.9, 200.0], [1, 1.3, 340.0]]:
		var b := _caught(row[0])
		assert_bool(BossDebuff.held(rig.player)).is_true()
		var t := _hold(b)
		assert_float(t).is_equal_approx(row[1], 0.06)
		assert_float(460.0 - rig.player.global_position.y).is_equal_approx(row[2], 16.0)
		assert_bool(BossDebuff.held(rig.player)).is_false()
		assert_bool(b.is_stunned()).is_false()  # 끝까지 끌림: 대장은 멀쩡, 이어 벤다
		assert_vector(rig.player.hinder.drift()).is_equal(Vector2.ZERO)
		b.free()
		rig.player.cc_guard = CcGuard.new()


func test_walking_away_is_dragged_less() -> void:
	var b := _caught(0)
	_hold(b, Vector2.DOWN)
	var kept := rig.player.global_position.y
	assert_float(kept).is_greater(460.0 - 90.0)  # 가만히 있으면 200 끌린다
	assert_float(kept).is_less(470.0)  # 걸어서는 못 달아난다


func test_one_dash_breaks_it_and_the_boss_reels() -> void:
	var b := _caught(0)
	for i in 12:
		_step(b)
	rig.player._dash_time_left = 0.1
	_step(b)
	assert_object(BossDebuff.of(b)).is_null()
	assert_int(int(b.get_meta(BossDebuff.BROKEN, 0))).is_equal(1)
	assert_float(b._stun_left).is_equal_approx(_chain().debuff.break_reel, 0.05)
	assert_bool(b.attack.is_chaining()).is_false()  # 이어지는 베기 없음
	rig.player._dash_time_left = 0.0


func test_only_one_debuff_at_a_time_and_guard_after() -> void:
	var b := _caught(0)
	var other := rig.boss(WAKI)
	assert_bool(BossDebuff.land(other, _chain(), rig.player)).is_false()
	assert_object(BossDebuff.of(other)).is_null()
	_hold(b)
	assert_bool(rig.player.cc_guard.active()).is_true()  # 끝나도 버팀이 남아 다른 적이 이어 못 건다
	assert_bool(BossDebuff.land(other, _chain(), rig.player)).is_false()


## 끄는 동안 대장은 새 수를 시작하지 않고, 지옥만 정해진 초 앞서 다음 베기의 예고가 열린다 (그 예고는 줄이지 않음).
func test_boss_waits_while_dragging_and_only_hell_overlaps() -> void:
	var d := _chain().debuff
	for mode in 3:
		var b := _caught(mode)
		var over := BossDebuffData.at(d.overlap, mode)
		assert_float(b.attack._timer).is_equal_approx(BossDebuffData.at(d.seconds, mode) - over, 0.01)
		assert_bool(over > 0.0).is_equal(mode == 2)
		if mode == 2:
			b.attack.data = _chain().follow_up
			b.attack.state = EnemyAttack.State.WINDUP
			b.attack._timer = b.attack.data.windup
			b.attack._windup_total = b.attack.data.windup
			_step(b)
			assert_float(b.attack._windup_total).is_equal_approx(over, 0.01)
			b.attack.state = EnemyAttack.State.READY
		BossDebuff.clear(b)
		b.free()
		rig.player.cc_guard = CcGuard.new()


func test_dead_boss_lets_go() -> void:
	var b := _caught(1)
	b.health.current = 0
	_step(b)
	assert_object(BossDebuff.of(b)).is_null()
	assert_bool(BossDebuff.held(rig.player)).is_false()


func test_data_keeps_the_rules() -> void:
	var a := _chain()
	assert_float(a.windup).is_greater_equal(0.9)
	assert_float(BossDebuffData.at(a.debuff.seconds, 0)).is_less_equal(1.0)  # 보통은 1초 안팎
	assert_str(a.debuff.word).is_not_empty()
	assert_object(WAKI.boss_feel.frenzy_pull.debuff).is_not_null()
