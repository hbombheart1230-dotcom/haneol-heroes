extends GdUnitTestSuite
## 죽림공 필살의 엇갈린 낫 (33, ScytheGrove): 대도 낫 자국도 두 줄 안에만, 첫 낫은 칠 때 이미 영웅을 지났고 둘째는 한 박자 뒤, 대는 낫이 지나는 차례대로 베인다.

const FRAME := "res://data/combat/boss_frame_chochungdo2_mantis.tres"


func _field(deg: float) -> ScytheGrove:
	var f := load(FRAME) as BossFrameData
	var v: ScytheGrove = auto_free(f.pilsal_field.make())
	v.setup(f.pilsal_field, f.pilsal_range_kind, Vector2(30, -20), Vector2.from_angle(deg_to_rad(deg)), f.pilsal_range_exit, f.pilsal_range_size, 0.8, StrikeField.FAR)
	add_child(v)
	v.set_process(false)
	return v


func _stalks(v: ScytheGrove) -> Array:
	return v._rows.filter(func(r: Dictionary) -> bool: return (r["col"] as Color).r > 0.75)


func test_grove_stands_only_on_the_two_lines() -> void:
	for deg in range(0, 360, 45):
		var v := _field(deg)
		assert_int(v._rows.size()).is_between(40, 260)
		assert_int(_stalks(v).size()).is_between(16, 29)
		for r in v._rows:
			var at := r["at"] as Vector2
			assert_bool(PilsalRange.inside(v.kind, v.center, v.dir, v.exit, at, v.size)).override_failure_message("%d도 %s" % [deg, at]).is_true()
		for r in _stalks(v):
			assert_bool(v.fits(r["at"], Vector2(0.0, -float(r["size"])))).is_true()


## 영웅을 가리는 대는 없다: 곁은 비우고, 바로 앞에 선 대는 발밑까지만.
func test_nothing_stands_over_the_hero() -> void:
	for deg: float in [45.0, 90.0, 20.0]:
		var v := _field(deg)
		for r in _stalks(v):
			var at := (r["at"] as Vector2) - v.center
			assert_float(at.length()).is_greater_equal(ScytheGrove.CLEAR)
			if at.y > 0.0 and absf(at.x) < 100.0:
				assert_float(float(r["size"])).is_less_equal(at.y * 0.81)


## 베인 윗동은 넘어가는 내내 두 줄 안에 떨어진다 (살 곳에 대가 눕지 않게).
func test_cut_tops_fall_on_the_lines() -> void:
	for deg in range(0, 360, 45):
		var v := _field(deg)
		for r in _stalks(v):
			var aim := Vector2.from_angle((r["col"] as Color).g * TAU)
			var h := float(r["size"])
			for n in 13:
				for s: float in [0.0, 0.5, 1.0]:
					for up: float in [h * 0.3, h]:
						var p := (r["at"] as Vector2) + ScytheGrove.top_at(up, h, aim, n * 0.05, s)
						assert_bool(PilsalShape.inside(v.kind, v.center, v.dir, v.exit + 14.0, p, v.size)).override_failure_message("%d도 %s 뒤 %.2f초" % [deg, p, n * 0.05]).is_true()


func test_second_cut_comes_a_beat_later() -> void:
	var v := _field(45.0)
	var a := v.d as ScytheGroveData
	var cuts := v._rows.filter(func(r: Dictionary) -> bool: return (r["col"] as Color).r < 0.25)
	assert_int(cuts.size()).is_equal(4)
	var first := cuts.filter(func(r: Dictionary) -> bool: return (r["col"] as Color).b < 0.5).map(func(r: Dictionary) -> float: return r["delay"]).min() as float
	var second := cuts.filter(func(r: Dictionary) -> bool: return (r["col"] as Color).b > 0.5).map(func(r: Dictionary) -> float: return r["delay"]).min() as float
	assert_float(first).is_less(0.0)  # 칠 때 이미 그어져 있다
	assert_float(second).is_equal_approx(a.next, 0.001)
	for r in _stalks(v):  # 벤 차례 = 낫이 그 자리를 지나는 때
		var turn := (r["col"] as Color).g * TAU
		var s := ((r["at"] as Vector2) - v.center).dot(Vector2.from_angle(turn))
		var from_start := float(r["delay"]) - s / a.sweep
		assert_bool(is_equal_approx(from_start, -a.lead) or absf(from_start - a.next) < 0.001 or absf(from_start + a.lead) < 0.001).is_true()


func test_warmed_only_where_used() -> void:
	assert_array(FxWarmup.collect([load(FRAME)])["flow"]).contains([ScytheGrove.SHADER])
	assert_array(FxWarmup.collect([load("res://data/combat/frame_gyeongbok.tres")])["flow"]).not_contains([ScytheGrove.SHADER])
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	assert_bool(StrikeField.warm_shader(host, ScytheGrove.SHADER)).is_true()
