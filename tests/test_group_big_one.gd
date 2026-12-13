extends GdUnitTestSuite
## K3 (12-13, 중장·정예 설계 공용): 무리 안 큰 수(group_big 또는 뽑기 기술)는 한 번에 하나. 작은 수·대장은 그대로.

const Rig := preload("res://tests/boss_check_windows_rig.gd")

var rig: Rig


func before_test() -> void:
	rig = Rig.new()
	rig.setup(self)


func after_test() -> void:
	Rig.teardown()


func _mid(at: Vector2) -> Enemy:
	var d := (load("res://data/enemies/waegun_soldier.tres") as EnemyData).duplicate() as EnemyData
	d.is_boss = false
	d.boss_feel = BossFeelData.new()
	var e := rig.sp.spawn_at(d, at)
	e.set_physics_process(false)
	BossStaging.attach(rig.sp, e)
	return e


func _atk(big: bool, draw_name: String = "") -> EnemyAttackData:
	var a := EnemyAttackData.new()
	a.group_big = big
	a.draw_name = draw_name
	a.windup = 1.0
	a.trigger_range = 2000.0
	return a


func _wind(e: Enemy, d: EnemyAttackData) -> void:
	e.attack.data = d
	e.attack.state = EnemyAttack.State.WINDUP


func test_second_big_waits_while_group_big_winds_up() -> void:
	var a := _mid(Vector2(100, 0))
	var b := _mid(Vector2(-100, 0))
	_wind(a, _atk(true))
	b.attack.data = _atk(true)
	var st := BossStaging.of(b)
	assert_bool(st.can_start(b.global_position)).is_false()
	b.attack.data = _atk(false, "뽑기")  # 뽑기 기술도 큰 수
	assert_bool(st.can_start(b.global_position)).is_false()
	b.attack.data = _atk(false)  # 작은 수는 그대로
	assert_bool(st.can_start(b.global_position)).is_true()
	a.attack.state = EnemyAttack.State.READY
	b.attack.data = _atk(true)
	assert_bool(st.can_start(b.global_position)).is_true()


func test_small_in_group_does_not_block_big() -> void:
	var a := _mid(Vector2(100, 0))
	var b := _mid(Vector2(-100, 0))
	_wind(a, _atk(false))
	b.attack.data = _atk(true)
	assert_bool(BossStaging.of(b).can_start(b.global_position)).is_true()


func test_switch_off_keeps_old_rule() -> void:
	var a := _mid(Vector2(100, 0))
	var b := _mid(Vector2(-100, 0))
	_wind(a, _atk(true))
	b.attack.data = _atk(true)
	var st := BossStaging.of(b)
	st.feel.group_big_one = false
	assert_bool(st.can_start(b.global_position)).is_true()


func test_boss_is_outside_group_rule() -> void:
	var a := _mid(Vector2(100, 0))
	var b := _mid(Vector2(-100, 0))
	_wind(a, _atk(true))
	b.attack.data = _atk(true)
	b.data.is_boss = true  # 대장은 무리 규칙 밖
	assert_bool(BossStaging.of(b).can_start(b.global_position)).is_true()


## 실제 시작 길: 고른 다음 공격(data)이 READY에 이미 들어 있고, 앞 중장이 같은 틱에 예고를 열면 뒤 중장은 그 틱에 막힌다.
func test_same_tick_start_order_blocks_second() -> void:
	var a := _mid(Vector2(100, 0))
	var b := _mid(Vector2(-100, 0))
	for e: Enemy in [a, b]:
		var pats: Array[EnemyAttackData] = [_atk(true)]
		e.attack.set_patterns(pats)
		e.attack._cooldown = 0.0
		e.attack.hold_left = 0.0  # 나온 뒤 숨 고르기 없이
	assert_bool(EnemyAttackPhase.may_start(a.attack, a.global_position, rig.player)).is_true()
	assert_bool(a.attack.begin_windup(a.global_position, rig.player)).is_true()
	assert_bool(EnemyAttackPhase.may_start(b.attack, b.global_position, rig.player)).is_false()
