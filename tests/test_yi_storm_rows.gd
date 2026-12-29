extends GdUnitTestSuite
## 칼바람 줄 놓기 (37): 넓게 장은 두 줄 이상이 막타 직전까지 남고, 그림은 화면 끝 안에, 맞는 거리는 그대로.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const HOLD := 0.2


func _storm(radius: float, cone: float) -> BladeStormSkill:
	var s := (YI.kit.charge as BladeStormSkill).duplicate() as BladeStormSkill
	s.radius = radius
	s.cone_deg = cone
	return s


## 0.45초부터 막타 0.1초 전까지 또렷한 줄이 늘 둘 이상 (3·4장).
func test_two_rows_stay_clear_until_the_finale() -> void:
	for wide: Vector2 in [Vector2(620, 80), Vector2(720, 78)]:
		var s := _storm(wide.x, wide.y)
		var l := s.look.crescent
		var total := YiFinalWave.hit_total(s, s.cut_total(1.0))
		var r := YiCrescentFx.swings(s, total)
		for i in 40:
			var t := lerpf(0.45, total - l.stay_end - 0.01, i / 39.0)
			var clear := 0
			for j in r:
				var at := YiCrescentFx.row_time(l, j, r, total, s)
				if at <= t and t <= at + YiStormRows.stay(s, l, j, r, at, total, HOLD) + 0.001:
					clear += 1
			assert_int(clear).override_failure_message("%s %.2f초 %d줄" % [wide, t, clear]).is_between(2, 3)


## 패 없는 칼바람은 머무는 초도 자리도 그대로.
func test_no_card_rows_are_untouched() -> void:
	var s := _storm(360.0, 100.0)
	var l := s.look.crescent
	for j in 4:
		assert_float(YiStormRows.stay(s, l, j, 4, 0.1, 1.0, HOLD)).is_equal(HOLD)
		var g := YiCrescentFx._row(s, l, Vector2.ZERO, Vector2.UP, j, 4)
		var p := YiStormRows.on_screen(s, l, Vector2.ZERO, Vector2.UP, j, 4, 540.0)
		assert_vector(p[0]).is_equal(g[0])
		assert_vector(p[1]).is_equal(g[1])


## 보통 폰(위 480)·폴드 안쪽(위 320) 모두 앞날이 화면 안이고, 줄은 차례로 앞으로 간다.
func test_rows_stop_inside_the_screen() -> void:
	for seen: float in [320.0, 480.0, 540.0]:
		var s := _storm(720.0, 78.0)
		var l := s.look.crescent
		var was := 0.0
		for j in 4:
			var p := YiStormRows.on_screen(s, l, Vector2.ZERO, Vector2.UP, j, 4, seen)
			var chord := (p[0] as Vector2).distance_to(p[1])
			var rc := YiBowStroke.crescent_rc(0.0, chord)
			var front := -((p[0] as Vector2) + (p[1] as Vector2)).y * 0.5 + rc - sqrt(rc * rc - chord * chord * 0.25)
			assert_float(front).override_failure_message("화면 %d 줄 %d 앞날 %.0f" % [seen, j, front]).is_less(seen)
			assert_float(front).is_greater(was + 15.0)
			was = front


## 긴 칼바람: 줄은 가는 폭보다 훨씬 길게 앞으로, 갈수록 짧아지지 않고 화면 끝 안.
func test_long_strokes_run_forward() -> void:
	var s := _storm(820.0, 23.0)
	s.line_k = 1
	var l := s.look.crescent
	var was := 0.0
	for j in 10:
		var p := YiStormRows.long_at(s, l, Vector2.ZERO, Vector2.UP, j, 10, YiCrescentFx.row_time(l, j, 10, 1.8, s), 1.8, 540.0)
		var far := (p[1] as Vector2).length()
		assert_float((p[0] as Vector2).distance_to(p[1])).is_greater(l.long_px * 3.0)
		assert_float(far).is_less(540.0)
		assert_float(far).is_greater_equal(was - 0.5)
		was = far
	assert_float(was).is_greater(480.0)
