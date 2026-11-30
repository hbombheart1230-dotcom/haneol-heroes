extends GdUnitTestSuite
## 지옥 장치 박자 (0.4.4 D1): StageHazardData.period_mult_by_level → HazardClock.period_mult → StageHazards.level ← StageApply.
## 예고 길이는 그대로, 기다림만 짧아진다. 보통·어려움은 전과 같다.

const CANNON := preload("res://data/stages/hazards/hansan_cannon.tres")
const FIRE := preload("res://data/stages/hazards/manchuria_fire.tres")
const DT := 1.0 / 60.0


class _M:
	extends RefCounted
	var player: Player = null
	var spawner: EnemySpawner = null
	var run_config := RunConfig.new()
	var state = null
	var tutorial_director = null

	func is_choosing() -> bool:
		return false


func after_test() -> void:
	for n in get_children():
		if n is StageHazards:
			n.free()


func _clock(mult: float) -> HazardClock:
	var d := StageHazardData.new()  # first 6 · period 12 · warn 1.2
	var c := HazardClock.new(d)
	c.set_period_mult(mult)
	return c


## seconds초 돌려 일어난 일과 시각 (0.05초 단위 정수).
func _run(c: HazardClock, seconds: float, boss: bool = false) -> Array:
	var out := []
	var t := 0.0
	while t < seconds - 0.0001:
		t += DT
		var ev := c.step(DT, true, boss)
		if ev != HazardClock.Event.NONE:
			out.append([ev, roundi(t * 20.0)])
	return out


func test_default_table_speeds_up_only_hell() -> void:
	var d := StageHazardData.new()
	assert_float(d.period_mult_at(0)).is_equal(1.0)
	assert_float(d.period_mult_at(1)).is_equal(1.0)
	assert_float(d.period_mult_at(2)).is_equal_approx(0.7, 0.0001)
	assert_float(d.period_mult_at(5)).is_equal_approx(0.7, 0.0001)  # 표 끝을 넘으면 마지막 값
	assert_float(d.period_mult_at(-1)).is_equal(1.0)
	d.period_mult_by_level = PackedFloat32Array()
	assert_float(d.period_mult_at(2)).is_equal(1.0)


func test_hell_clock_waits_less_but_warns_just_as_long() -> void:
	# 첫 예고 6 × 0.7 = 4.2초, 예고 1.2초 그대로, 다음 예고 4.2 + 8.4 = 12.6초.
	assert_array(_run(_clock(0.7), 13.0)).is_equal([[HazardClock.Event.WARN, 84], [HazardClock.Event.STRIKE, 108],
		[HazardClock.Event.WARN, 252]])


func test_normal_clock_is_unchanged() -> void:
	assert_array(_run(_clock(1.0), 19.0)).is_equal([[HazardClock.Event.WARN, 120], [HazardClock.Event.STRIKE, 144],
		[HazardClock.Event.WARN, 360]])


func test_hell_multiplies_with_the_boss_stretch() -> void:
	var c := _clock(0.7)
	assert_array(_run(c, 6.6, true)).is_empty()  # 6 × 0.7 × 1.6 = 6.72초
	assert_array(_run(c, 0.2, true)).has_size(1)


func test_setting_the_mult_twice_does_not_compound() -> void:
	var c := _clock(0.7)
	c.set_period_mult(0.7)
	assert_float(c.wait).is_equal_approx(4.2, 0.0001)
	c.set_period_mult(1.0)
	assert_float(c.wait).is_equal_approx(6.0, 0.0001)


func test_stage_hazards_level_reaches_devices_before_and_after_setup() -> void:
	var hz := StageHazards.new()
	add_child(hz)
	var list: Array[StageHazardData] = [CANNON, FIRE]
	hz.setup(list)  # 무대가 먼저 만들어지고 (Arena.apply_theme) 단계는 뒤에 들어온다 (StageApply._wire_hazards)
	hz.level = 2
	for n in hz.get_children():
		var c: HazardClock = n.get(&"clock")
		assert_float(c.period_mult).is_equal_approx(0.7, 0.0001)
		assert_float(c.wait).is_equal_approx(c.data.first_delay * 0.7, 0.0001)
	hz.setup(list)  # 구역 넘기: 새 장치도 같은 단계
	for n in hz.get_children():
		assert_float((n.get(&"clock") as HazardClock).period_mult).is_equal_approx(0.7, 0.0001)
	hz.level = 0
	for n in hz.get_children():
		var c: HazardClock = n.get(&"clock")
		assert_float(c.period_mult).is_equal(1.0)
		assert_float(c.wait).is_equal_approx(c.data.first_delay, 0.0001)


func test_stage_apply_reads_the_chosen_difficulty() -> void:
	for lv in [-1, 0, 1, 2]:
		var m := _M.new()
		m.run_config.difficulty_level = lv
		var hz := StageHazards.new()
		add_child(hz)
		StageApply._wire_hazards(m, hz)
		assert_int(hz.level).is_equal(maxi(lv, 0))
		hz.free()
