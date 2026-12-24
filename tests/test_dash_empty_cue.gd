extends GdUnitTestSuite
## 내닫기 칸이 비어 튕길 때의 신호 (DashEmptyCue·DashEmptyGate): 비었을 때만, 0.25초에 한 번, 내닫기 결과는 그대로.

const DT := 1.0 / 60.0

var player: Player
var cue: DashEmptyCue
var blocked_n := 0


func before_test() -> void:
	blocked_n = 0
	player = auto_free(Player.new())
	player.dash_blocked.connect(func(_d: Vector2) -> void: blocked_n += 1)
	cue = auto_free(DashEmptyCue.new())
	cue.player = player
	add_child(cue)


func test_gate_limits_to_one_per_gap() -> void:
	var g := DashEmptyGate.new()
	assert_bool(g.try_fire(0.25, 0.2)).is_true()
	assert_bool(g.try_fire(0.25, 0.2)).is_false()
	g.tick(0.24)
	assert_bool(g.try_fire(0.25, 0.2)).is_false()
	g.tick(0.02)
	assert_bool(g.try_fire(0.25, 0.2)).is_true()
	assert_int(g.fired).is_equal(2)


func test_gate_pulse_runs_one_to_zero_within_duration() -> void:
	var g := DashEmptyGate.new()
	assert_float(g.pulse()).is_equal(0.0)
	g.try_fire(0.25, 0.2)
	assert_float(g.pulse()).is_equal(1.0)
	g.tick(0.1)
	assert_float(g.pulse()).is_equal_approx(0.5, 0.001)
	g.tick(0.11)
	assert_float(g.pulse()).is_equal(0.0)


func test_cue_only_when_empty() -> void:
	player.dash.charges = 1
	assert_bool(player.request_dash(Vector2.RIGHT)).is_true()
	assert_int(blocked_n).is_equal(0)
	assert_int(player.dash.empty_gate.fired).is_equal(0)
	player.dash.charges = 0
	player.dash._progress = 0.0
	player._dash_time_left = 0.0  # 내닫기 끝난 뒤
	assert_bool(player.request_dash(Vector2.LEFT)).is_false()
	assert_int(blocked_n).is_equal(1)
	assert_int(player.dash.empty_gate.fired).is_equal(1)


func test_cue_at_most_every_quarter_second() -> void:
	player.dash.charges = 0
	for i in 30:  # 0.5초 동안 매 틀 누름
		player.request_dash(Vector2.LEFT)
		player.dash.update(DT)
	assert_int(blocked_n).is_equal(30)  # 알림 신호는 그대로
	assert_int(player.dash.empty_gate.fired).is_between(2, 3)  # 그림·소리는 0.25초에 한 번


func test_dash_result_unchanged_by_cue() -> void:
	player.dash.charges = 0
	var before := player.dash.charges
	var pos := player.global_position
	assert_bool(player.request_dash(Vector2.RIGHT)).is_false()
	assert_int(player.dash.charges).is_equal(before)
	assert_bool(player.is_dashing()).is_false()
	assert_vector(player.global_position).is_equal(pos)
	assert_float(player.dash.get_recharge_ratio()).is_equal(0.0)


func test_no_cue_in_sim_clock() -> void:
	GameTime.clock = func() -> int: return 0
	player.dash.charges = 0
	player.request_dash(Vector2.RIGHT)
	GameTime.clock = Callable()
	assert_int(player.dash.empty_gate.fired).is_equal(0)
