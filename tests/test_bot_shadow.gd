extends GdUnitTestSuite
## 봇 20 (12-25): 그림자 사본이 되풀이할 자리에서 비키기를 배움 (BotShadow). 봇 18은 셈만 하고 그대로다.

const SHADOW := preload("res://data/enemies/myeong_shadow.tres")
const DT := 1.0 / 60.0

var _keep: Dictionary


func before_test() -> void:
	BossSim.reset_globals()
	_keep = BotHands.P
	BotHands.P = BotProfile.of("human")
	BotShadow.reset()


func after_test() -> void:
	BotHands.P = _keep
	BotShadow.reset()
	BossSim.reset_globals()


func test_name_is_bot18_with_one_more_habit() -> void:
	assert_str(BotHands.base_of("v20persona7")).is_equal("persona7")
	assert_str(BotHands.hand_of("v20panel", 11, 3)).is_equal("v20persona0")
	assert_bool(BotHands.refuses("v20persona7", "res://tools/sim/game_autopilot.gd")).is_false()
	assert_bool(BotShadow.on()).is_false()


func test_need_spans_knowing_to_never() -> void:
	assert_int(BotShadow.need(0.0)).is_equal(0)
	assert_int(BotShadow.need(0.21)).is_equal(1)
	assert_int(BotShadow.need(0.8)).is_equal(BotShadow.MOST)
	assert_int(BotShadow.need(0.9)).is_equal(BotShadow.NEVER)
	var v: Array = BotPersona.PANEL.map(func(i: int) -> int: return BotShadow.need(BotPersona.axis_of(i, "sh_need", BotShadow.AXES["sh_need"])))
	assert_array(v).override_failure_message(str(v)).contains([0, BotShadow.NEVER])
	assert_bool(v.any(func(n: int) -> bool: return n > 0 and n < BotShadow.NEVER)).override_failure_message(str(v)).is_true()


## 처음부터 아는 손은 비켜서 안 맞고, 끝까지 모르는 손은 맞고, 배우는 손은 맞아 본 뒤에 비킨다.
func test_knows_steps_off_and_never_does_not() -> void:
	assert_array(_rounds(0.0, 3)).is_equal([false, false, false])
	assert_array(_rounds(1.0, 3)).is_equal([true, true, true])
	assert_array(_rounds(0.35, 4)).is_equal([true, true, false, false])  # 두 번 맞아 보고 안다


## 작정을 안 했으면 치켜드는 것을 보고: 반응이 느리면 못 비키고, 아주 빠르면 비킨다.
func test_cue_is_read_with_own_reaction() -> void:
	assert_array(_rounds(0.0, 2, 0.0, 0.5)).is_equal([true, true])
	assert_array(_rounds(0.0, 2, 0.0, 0.02)).is_equal([false, false])


func test_leaves_the_turn_to_dodging_and_answers() -> void:
	var w := _world(0.0, 1.0, 0.3)
	BotShadow._note(Vector2.ZERO, 5.0)
	BotShadow._since = 0.0
	assert_str(BotShadow.tick(w["bot"], w["e"], null, [], "walk", true, 5.1)).is_equal("")
	assert_str(BotShadow.tick(w["bot"], w["e"], null, [], "", false, 5.1)).is_equal("")
	assert_str(BotShadow.tick(w["bot"], w["e"], null, [], "", true, 5.1)).is_equal("walk")


func _world(need: float, plan: float, react: float) -> Dictionary:
	BotShadow.reset()
	BotHands.P["sh_need"] = need
	BotHands.P["sh_plan"] = plan
	BotHands.P["sh_lag"] = 0.0
	BotHands.P["react"] = [react, react]
	var p: Player = auto_free(Player.new())
	p.hero = preload("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.set_physics_process(false)
	var e: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	e.data = SHADOW
	add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector2(100, 0)
	e.target = p
	var m := e.get_node_or_null(NodePath(String(ShadowMirror.NODE))) as ShadowMirror
	if m == null:
		m = ShadowMirror.attach(e, SHADOW.mirror_copy)
	m.set_physics_process(false)
	var bot := StageSim.new(self)
	bot.player = p
	BotShadow.watch(p, [e], 0.0)
	return {"p": p, "e": e, "m": m, "bot": bot}


## 내닫기 n번을 흉내: 판마다 사본에 맞았나. 걸음은 영웅 빠르기 그대로 (가속 없이).
func _rounds(need: float, n: int, plan := 1.0, react := 0.3) -> Array:
	var w := _world(need, plan, react)
	var p: Player = w["p"]
	var m: ShadowMirror = w["m"]
	var now := 1.0
	var out: Array = []
	m._physics_process(DT)
	for k in n:
		var hp := p.health.current
		p._dash_time_left = 0.1
		BotShadow.watch(p, [w["e"]], now)
		p._dash_time_left = 0.0
		m._on_dash_ended()
		for i in 150:
			now += DT
			var was := p.health.current
			m._physics_process(DT)
			if p.health.current < was:
				BotShadow.on_hit(w["e"], was - p.health.current, now)
			BotShadow.watch(p, [w["e"]], now)
			p.set_move_input(Vector2.ZERO)
			if BotShadow.tick(w["bot"], w["e"], null, [], "", true, now) == "walk":
				p.global_position += p.move_input * p.move_speed * DT
		out.append(p.health.current < hp)
	return out
