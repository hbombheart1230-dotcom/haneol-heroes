extends GdUnitTestSuite
## 대장과 호위의 순수 규칙 (BossEscort.fits · resting · controls): 어느 타에 붙고 언제를 빈틈으로 보나.


## 묶거나 끄는 수에는 안 붙는다.
func test_never_on_a_grab() -> void:
	var a := EnemyAttack.new(EnemyAttackData.new())
	a.data.move_name = "묶기"
	a.data.windup = 1.0
	var d := BossEscortData.new()
	d.move = &"묶기"
	a._timer = 0.2
	assert_bool(BossEscort.fits(a, d)).is_true()
	a.data.root_time = 0.8
	assert_bool(BossEscort.fits(a, d)).is_false()
	a.data.root_time = 0.0
	a.data.follow_up = EnemyAttackData.new()  # 제 연속기가 남았으면 아니고, 뒤에 붙은 다른 수(똑똑함 이어치기)면 붙는다
	a.data.follow_up.move_name = "묶기"
	assert_bool(BossEscort.fits(a, d)).is_false()
	a.data.follow_up.move_name = ""
	assert_bool(BossEscort.fits(a, d)).is_true()
	a.data.kind = EnemyAttackData.Kind.PULL
	assert_bool(BossEscort.fits(a, d)).is_false()


## 정해지지 않은 기술에 붙을 때: 표시로 늦게 터지는 것과 표시로 끄는 것에는 안 붙는다.
func test_any_move_but_never_late_marks() -> void:
	var a := EnemyAttack.new(EnemyAttackData.new())
	a.data.move_name = "딴 기술"
	var d := BossEscortData.new()
	d.move = &"정한 기술"
	assert_bool(BossEscort.fits(a, d)).is_false()
	assert_bool(BossEscort.fits(a, d, true)).is_true()
	a.data.marks = BossMarkData.new()
	assert_bool(BossEscort.fits(a, d, true)).is_false()
	d.move = &"딴 기술"
	assert_bool(BossEscort.fits(a, d, true)).is_true()
	a.data.marks.pull_to_line = 110.0
	assert_bool(BossEscort.fits(a, d, true)).is_false()


## 대장의 회복: 이어질 타가 없고 늦게 터질 것이 다 끝났을 때만 빈틈.
func test_resting_after_the_last_hit() -> void:
	var a := EnemyAttack.new(EnemyAttackData.new())
	a.state = EnemyAttack.State.RECOVER
	a._since_strike = 0.05
	assert_bool(BossEscort.resting(a)).is_false()  # 양옆 띠가 아직
	a._since_strike = 0.2
	assert_bool(BossEscort.resting(a)).is_true()
	a.data.marks = BossMarkData.new()
	assert_bool(BossEscort.resting(a)).is_false()
	a.data.marks = null
	a.data.follow_up = EnemyAttackData.new()
	assert_bool(BossEscort.resting(a)).is_false()
	a._skip_follow = true
	assert_bool(BossEscort.resting(a)).is_true()
	a.state = EnemyAttack.State.READY
	a._chained = true
	assert_bool(BossEscort.resting(a)).is_false()
