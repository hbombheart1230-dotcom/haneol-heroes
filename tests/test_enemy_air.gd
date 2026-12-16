extends GdUnitTestSuite
## EnemyAir (띄워서 패기 공중 몸, 순수 계산 — 사용자 12-16 광개토 안 B): 중력·다시 띄우기 상한·안 맞으면 빨리 떨어짐·내리꽂기.

const DT := 1.0 / 60.0


func _fly(a: EnemyAir, drop_after: float = 99.0, drop_mult: float = 1.0, until := 3.0) -> Array:
	var t := 0.0
	var peak := 0.0
	while t < until:
		t += DT
		var landed := a.tick(DT, drop_after, drop_mult)
		peak = maxf(peak, a.h)
		if landed:
			return [t, peak]
	return [t, peak]


## 높이 70을 0.6초 동안: 가운데쯤 70, 0.6초쯤 내려앉는다.
func test_launch_height_and_float_time() -> void:
	var a := EnemyAir.new()
	a.launch(70.0, EnemyAir.gravity_for(70.0, 0.6), 3, true)
	assert_bool(a.active()).is_true()
	var r := _fly(a)
	assert_float(r[1]).is_equal_approx(70.0, 3.0)
	assert_float(r[0]).is_equal_approx(0.6, 0.04)
	assert_bool(a.active()).is_false()


## 더 높이 띄우면 같은 중력으로 더 오래 (정복자 120 → 약 0.79초).
func test_higher_launch_floats_longer() -> void:
	var a := EnemyAir.new()
	a.launch(120.0, EnemyAir.gravity_for(70.0, 0.6), 3, true)
	var r := _fly(a)
	assert_float(r[1]).is_equal_approx(120.0, 4.0)
	assert_float(r[0]).is_equal_approx(0.6 * sqrt(120.0 / 70.0), 0.05)


## 마지막으로 띄운 뒤 0.35초 안 맞으면 세 배 중력: 0.6초보다 일찍 (하지만 2타 0.37초보다는 늦게) 내려앉는다.
func test_no_hit_drop_lands_earlier() -> void:
	var a := EnemyAir.new()
	a.launch(70.0, EnemyAir.gravity_for(70.0, 0.6), 3, true)
	var r := _fly(a, 0.35, 3.0)
	assert_float(r[0]).is_less(0.58)
	assert_float(r[0]).is_greater(0.42)


## 다시 띄우기: 공중에서만, 상한까지. 오른 높이 약 40, 떠 있는 시간이 늘어난다.
func test_relift_cap_and_extend() -> void:
	var g := EnemyAir.gravity_for(70.0, 0.6)
	var a := EnemyAir.new()
	assert_bool(a.relift(40.0)).is_false()  # 바닥이면 없음
	a.launch(70.0, g, 3, true)
	for i in 18:  # 0.3초: 꼭대기쯤
		a.tick(DT, 99.0, 1.0)
	var at := a.h
	assert_bool(a.relift(40.0)).is_true()
	var peak := 0.0
	for i in 16:  # 다시 띄운 뒤 꼭대기 (약 0.23초)
		a.tick(DT, 99.0, 1.0)
		peak = maxf(peak, a.h)
	assert_float(peak - at).is_equal_approx(40.0, 4.0)
	assert_bool(a.relift(40.0)).is_true()
	assert_bool(a.relift(40.0)).is_true()
	assert_bool(a.relift(40.0)).is_false()  # 넷째는 상한 3에 걸림
	assert_int(a.lifts).is_equal(3)


## 낙법 (어려움·지옥): 상한 2·1.
func test_caps_two_and_one() -> void:
	for cap in [2, 1]:
		var a := EnemyAir.new()
		a.launch(70.0, EnemyAir.gravity_for(70.0, 0.6), cap, true)
		var n := 0
		for i in 5:
			n += 1 if a.relift(40.0) else 0
		assert_int(n).is_equal(cap)


## 내리꽂기: 아래로 세게, 바로 바닥. 내리꽂힌 몸은 다시 띄우지 않는다.
func test_slam_drives_down() -> void:
	var a := EnemyAir.new()
	a.launch(70.0, EnemyAir.gravity_for(70.0, 0.6), 3, true)
	for i in 18:
		a.tick(DT, 99.0, 1.0)
	assert_bool(a.slam(900.0)).is_true()
	assert_bool(a.relift(40.0)).is_false()
	var r := _fly(a)
	assert_float(r[0]).is_less(0.1)
	assert_bool(a.slammed).is_true()
	assert_bool(EnemyAir.new().slam(900.0)).is_false()


## 공중에서 다시 띄우기(처음 띄우기)는 지금 오르는 속도보다 낮아지지 않는다.
func test_launch_while_airborne_never_lowers() -> void:
	var g := EnemyAir.gravity_for(70.0, 0.6)
	var a := EnemyAir.new()
	a.launch(120.0, g, 3, true)
	a.tick(DT, 99.0, 1.0)
	var v := a.vy
	a.launch(70.0, g, 3, true)
	assert_float(a.vy).is_greater_equal(v)


## 띄워진 몸을 또 띄우면 (뇌진격 여진·두 번째 뇌진격) 다시 띄우기 상한을 쓴다 — 상한 없이 계속 뜨지 않게.
func test_launch_on_airborne_counts_against_cap() -> void:
	var a := EnemyAir.new()
	var g := EnemyAir.gravity_for(70.0, 0.6)
	a.launch(70.0, g, 2, true)
	assert_bool(a.launch(70.0, g, 2, true)).is_true()
	assert_bool(a.relift(40.0)).is_true()
	assert_bool(a.launch(70.0, g, 2, true)).is_false()
	assert_int(a.lifts).is_equal(2)
	while a.active():
		a.tick(DT, 99.0, 1.0)
	assert_bool(a.launch(70.0, g, 2, true)).is_true()  # 내려앉은 뒤는 처음부터
	assert_int(a.lifts).is_equal(0)


## 진행은 0에서 1로 늘어난다 (나는 동작 칸).
func test_progress_rises() -> void:
	var a := EnemyAir.new()
	a.launch(70.0, EnemyAir.gravity_for(70.0, 0.6), 3, true)
	var last := -1.0
	while a.active():
		a.tick(DT, 99.0, 1.0)
		if a.active():
			assert_float(a.progress()).is_greater_equal(last - 0.001)
			last = a.progress()
	assert_float(last).is_greater(0.85)
