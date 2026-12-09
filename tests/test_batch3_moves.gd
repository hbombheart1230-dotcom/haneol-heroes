extends GdUnitTestSuite
## 적 다양화 3묶음 (요동·신라, 12-08): 요동 창병 긴 찌르기, 요동 땅굴 공병 (땅굴 솟기), 요동 기병 회전 베기,
## 신라 창 장 3단 찌르기 (길어짐), 신라 뛰어드는 졸병 (뛰어 덮치기). 졸병 능력치는 그대로, 하는 짓만.

const SOLDIER := preload("res://data/enemies/yodong_soldier.tres")
const SPEAR := preload("res://data/enemies/yodong_spear.tres")
const SAPPER := preload("res://data/enemies/yodong_sapper.tres")
const RIDER := preload("res://data/enemies/yodong_rider.tres")
const SILLA_SPEAR := preload("res://data/enemies/silla_spear.tres")
const SILLA := preload("res://data/enemies/silla_wae_soldier.tres")
const JUMPER := preload("res://data/enemies/silla_wae_jumper.tres")
const YODONG := preload("res://data/stages/yodong_402.tres")
const SILLA_ST := preload("res://data/stages/silla_relief_400.tres")


func test_grunts_keep_stats() -> void:
	for pair in [[SAPPER, SOLDIER], [SPEAR, SOLDIER], [JUMPER, SILLA]]:
		assert_int(pair[0].max_hp).is_equal(pair[1].max_hp)
		assert_float(pair[0].move_speed).is_equal(pair[1].move_speed)
		assert_int(pair[0].attack.damage).is_equal(pair[1].attack.damage)


func test_spear_is_long_thrust() -> void:
	var a := SPEAR.attack
	assert_int(a.kind).is_equal(EnemyAttackData.Kind.THRUST)
	assert_float(a.length).is_greater_equal(170.0 * 1.5)


func test_sapper_burrows_and_tell_reads() -> void:
	var a := SAPPER.attack
	assert_bool(a.leap).is_true()
	assert_int(a.leap_style).is_equal(EnemyAttackData.LeapStyle.BURROW)
	assert_float(a.windup).is_greater(LeapFeelData.default().burrow_tell_show + 0.4)  # 자취 뒤 빨강 0.8초가 들어감
	assert_bool(SOLDIER.attack.leap).is_false()  # 원래 졸병은 그대로


func test_rider_spin_and_spear_triple() -> void:
	var spin: EnemyAttackData = null
	for a: EnemyAttackData in RIDER.patterns:
		if a.draw_name == "말 위 회전 베기":
			spin = a
	assert_object(spin).is_not_null()
	assert_float(spin.angle_degrees).is_equal(360.0)
	var t1: EnemyAttackData = null
	for a: EnemyAttackData in SILLA_SPEAR.patterns:
		if a.draw_name == "3단 찌르기":
			t1 = a
	assert_object(t1).is_not_null()
	var t2 := t1.follow_up
	var t3 := t2.follow_up if t2 else null
	assert_object(t3).is_not_null()
	assert_bool(t1.length < t2.length and t2.length < t3.length).is_true()  # 찌를 때마다 길어짐
	assert_float(t3.recovery).is_greater_equal(1.0)  # 셋째 뒤 빈틈


func test_waves_mix_in_new_grunts() -> void:
	assert_int(_count(YODONG, SAPPER)).is_between(6, 14)  # 12-09 재주 적 물결마다 둘 (첫 무리에도)
	assert_int(_count(SILLA_ST, JUMPER)).is_between(8, 16)


func _count(st: StageTheme, d: EnemyData) -> int:
	var n := 0
	for w: WaveData in st.waves.waves:
		n += w.enemies.count(d)
	return n
