extends GdUnitTestSuite
## 적장끼리 겹치지 않기 (사용자 19.1.1 12-10): CommanderSpacing 몸 간격·둘레 각·차례 엇갈림.


func after_test() -> void:
	CommanderSpacing.override = null


func _enemy(elite: bool, mid: bool = false, boss: bool = false) -> Enemy:
	var e: Enemy = auto_free(Enemy.new())
	e.data = EnemyData.new()
	e.data.is_elite = elite
	e.data.is_boss = boss
	if mid:
		e.data.boss_feel = BossFeelData.new()
	return e


func test_who_is_commander_and_who_yields() -> void:
	assert_bool(CommanderSpacing.is_commander(_enemy(false))).is_false()
	assert_bool(CommanderSpacing.yields(_enemy(true))).is_true()
	assert_bool(CommanderSpacing.yields(_enemy(true, true))).is_true()
	var boss := _enemy(true, true, true)
	assert_bool(CommanderSpacing.is_commander(boss)).is_true()
	assert_bool(CommanderSpacing.yields(boss)).is_false()  # 우두머리는 밀리지도 기다리지도 않는다


func test_body_push_inside_gap_only() -> void:
	assert_vector(CommanderSpacing.body_push(Vector2(100, 0), Vector2.ZERO, 80.0)).is_equal(Vector2.ZERO)
	var p := CommanderSpacing.body_push(Vector2(40, 0), Vector2.ZERO, 80.0)
	assert_vector(p).is_equal_approx(Vector2(0.5, 0), Vector2(0.001, 0.001))
	assert_float(CommanderSpacing.body_push(Vector2.ZERO, Vector2.ZERO, 80.0).length()).is_equal_approx(1.0, 0.001)


## 영웅 둘레 같은 쪽에 몰린 둘은 서로 반대로 돈다; 각이 넉넉하거나 멀면 그대로.
func test_arc_push_spreads_around_hero() -> void:
	var hero := Vector2.ZERO
	var a := CommanderSpacing.arc_push(Vector2(200, 20), Vector2(200, -20), hero, 340.0, 70.0, true)
	var b := CommanderSpacing.arc_push(Vector2(200, -20), Vector2(200, 20), hero, 340.0, 70.0, false)
	assert_float(a.y).is_greater(0.0)
	assert_float(b.y).is_less(0.0)
	assert_vector(CommanderSpacing.arc_push(Vector2(200, 0), Vector2(-200, 0), hero, 340.0, 70.0, true)).is_equal(Vector2.ZERO)
	assert_vector(CommanderSpacing.arc_push(Vector2(500, 0), Vector2(200, 10), hero, 340.0, 70.0, true)).is_equal(Vector2.ZERO)
	var same := CommanderSpacing.arc_push(Vector2(200, 0), Vector2(150, 0), hero, 340.0, 70.0, true)
	var same2 := CommanderSpacing.arc_push(Vector2(150, 0), Vector2(200, 0), hero, 340.0, 70.0, false)
	assert_float(same.y * same2.y).is_less(0.0)  # 같은 각: 씨앗으로 갈라 반대쪽


func test_clash_window() -> void:
	assert_bool(CommanderSpacing.clashes(0.5, 0.6, 0.45)).is_true()
	assert_bool(CommanderSpacing.clashes(1.0, 0.3, 0.45)).is_false()
	assert_bool(CommanderSpacing.clashes(0.5, 1.2, 0.45)).is_false()


func test_toggles_and_grunts_untouched() -> void:
	var d := CommanderSpacing.data().duplicate() as CommanderSpacingData
	d.spread_on = false
	d.stagger_on = false
	CommanderSpacing.override = d
	assert_vector(CommanderSpacing.push(_enemy(true))).is_equal(Vector2.ZERO)
	assert_bool(CommanderSpacing.holds(_enemy(true))).is_false()
	CommanderSpacing.override = null
	assert_vector(CommanderSpacing.push(_enemy(false))).is_equal(Vector2.ZERO)
	assert_bool(CommanderSpacing.holds(_enemy(false))).is_false()


## 치는 시각: 늦게 치기 머묾을 내 쪽엔 더하고, 상대가 머묾 중이면 두 번 세지 않는다 (검토 12-10).
func test_strike_time_counts_late_hold_once() -> void:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SLAM
	d.windup = 0.85
	var mine := EnemyAttack.new(d)
	mine.late_hold = 0.3
	assert_float(CommanderSpacing.strike_in_new(mine)).is_equal_approx(TellShowData.get_default().windup_for(d, 0) + 0.3, 0.001)
	var other := EnemyAttack.new(d)
	other.late_hold = 0.3
	other._timer = 0.4
	assert_float(CommanderSpacing.strike_in(other)).is_equal_approx(0.7, 0.001)
	other._holding = true
	other._timer = 0.1
	assert_float(CommanderSpacing.strike_in(other)).is_equal_approx(0.1, 0.001)
