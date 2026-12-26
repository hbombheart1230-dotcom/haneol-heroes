extends GdUnitTestSuite
## 봇 22-사람 후보 1 (12-26): 한 번에 하나씩 판단 (BotFocus). 끄면 셈만 하고 기다림은 0이다.

const PAIR := preload("res://tools/sim/ap/pair_run.gd")
const DASH := 260.0
const HERO := Vector2(0, 100)

var _on: bool
var _top: float


func before_test() -> void:
	_on = BotFocus.ON
	_top = BotFocus.TOP
	BotFocus.ONE = true
	BotFocus.ON = true
	BotFocus.reset()
	BotFocus._k = 0.3


func after_test() -> void:
	BotFocus.ON = _on
	BotFocus.TOP = _top
	BotFocus.reset()


func _circle(at: Vector2, radius := 900.0) -> EnemyAttack:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SHOCKWAVE
	d.radius = radius
	var a := EnemyAttack.new(d)
	a.aim_origin = at
	a.aim_dir = Vector2.RIGHT
	a.state = EnemyAttack.State.WINDUP
	return a


func _info(missed := false) -> Dictionary:
	return {"e": null, "name": "x", "missed": missed, "notice": 1.4}


func _meet(a: EnemyAttack, now: float, info := {}) -> float:
	return BotFocus.meet(info if not info.is_empty() else _info(), a, HERO, DASH, now)


## 첫 예고는 그대로, 둘째는 앞 판단이 남은 만큼, 셋째는 둘을 다 기다린다.
func test_second_waits_for_the_rest_of_the_first() -> void:
	assert_float(_meet(_circle(Vector2.ZERO), 1.0)).is_equal(0.0)
	assert_float(_meet(_circle(Vector2(10, 0)), 1.1)).is_equal_approx(0.2, 0.001)
	assert_float(_meet(_circle(Vector2(20, 0)), 1.1)).is_equal_approx(0.5, 0.001)
	assert_int(int(BotFocus.c["queued"])).is_equal(2)


func test_late_enough_or_ended_first_costs_nothing() -> void:
	var a := _circle(Vector2.ZERO)
	_meet(a, 1.0)
	assert_float(_meet(_circle(Vector2(10, 0)), 1.31)).is_equal(0.0)
	BotFocus._live = []
	_meet(a, 2.0)
	a.state = EnemyAttack.State.RECOVER
	assert_float(_meet(_circle(Vector2(10, 0)), 2.01)).is_equal(0.0)


## 앞 예고를 피해 내닫을 자리가 새 예고도 벗어나면 한 판단.
func test_one_dash_out_of_both_is_one_decision() -> void:
	_meet(_circle(Vector2.ZERO, 150.0), 1.0)
	assert_float(_meet(_circle(Vector2(10, 0), 150.0), 1.05)).is_equal(0.0)
	assert_int(int(BotFocus.c["one"])).is_equal(1)
	assert_int(int(BotFocus.c["queued"])).is_equal(0)
	BotFocus.ONE = false
	assert_float(_meet(_circle(Vector2(20, 0), 150.0), 1.05)).is_equal_approx(0.25, 0.001)
	BotFocus.ONE = true


func test_missed_or_harmless_does_not_queue() -> void:
	_meet(_circle(Vector2.ZERO), 1.0, _info(true))
	_meet(_circle(Vector2(5000, 0)), 1.0)
	assert_int(int(BotFocus.c["threat"])).is_equal(0)
	assert_float(_meet(_circle(Vector2(10, 0)), 1.05)).is_equal(0.0)


## 소리·번쩍으로 알아채는 때도 함께 밀린다.
func test_sound_and_flash_wait_too() -> void:
	_meet(_circle(Vector2.ZERO), 1.0)
	var inf := _info()
	inf["sound_at"] = 1.3
	inf["flash_react"] = 0.3
	assert_float(_meet(_circle(Vector2(10, 0)), 1.1, inf)).is_equal_approx(0.2, 0.001)
	assert_float(inf["sound_at"]).is_equal_approx(1.5, 0.001)
	assert_float(inf["flash_react"]).is_equal_approx(0.5, 0.001)


func test_learned_attack_costs_less() -> void:
	assert_float(BotFocus.cost(0.35, 0.0)).is_equal_approx(0.35, 0.001)
	assert_float(BotFocus.cost(0.35, 1.0)).is_equal_approx(BotFocus.LOW, 0.001)
	assert_float(BotFocus.cost(0.35, 0.5)).is_between(0.15, 0.25)


func test_off_counts_but_never_waits() -> void:
	BotFocus.ON = false
	_meet(_circle(Vector2.ZERO), 1.0)
	var inf := _info()
	inf["sound_at"] = 1.3
	assert_float(_meet(_circle(Vector2(10, 0)), 1.1, inf)).is_equal(0.0)
	assert_float(inf["sound_at"]).is_equal(1.3)
	assert_int(int(BotFocus.c["queued"])).is_equal(1)


## 알아채기 전 맞음: 겹침 · 밀림 · 안 밀렸으면 알아챘을 것을 가른다.
func test_late_hits_are_split() -> void:
	BotFocus.on_late({"notice": 2.0}, 5, 1.5)
	BotFocus.on_late({"notice": 2.0, "fo_over": true, "fo_wait": 0.2}, 5, 1.9)
	BotFocus.on_late({"notice": 2.0, "fo_over": true, "fo_wait": 0.2}, 5, 1.5)
	assert_array(BotFocus.c["late"]).is_equal([3, 2, 0, 2, 1])


func test_width_spans_the_two_ends() -> void:
	var v: Array = BotPersona.PANEL.map(func(i: int) -> float: return BotPersona.axis_of(i, "fo_k", [BotFocus.LOW, BotFocus.HIGH, -0.5, 0.0, 1.0]))
	assert_float(v.min()).override_failure_message(str(v)).is_between(BotFocus.LOW, 0.12)
	assert_float(v.max()).override_failure_message(str(v)).is_between(0.27, BotFocus.HIGH)


func test_pair_runner_gives_each_seed_its_person() -> void:
	assert_str(PAIR.hand_for("v20", 11, 11, 3)).is_equal("v20persona0")
	assert_str(PAIR.hand_for("v20", 11 + 7 * 23, 11, 3)).is_equal("v20persona23")
	assert_str(PAIR.hand_for("v20", 2011 + 7 * 3, 2011, 3)).is_equal("v20persona1")
	assert_array(PAIR.ARMS["base"].keys()).is_empty()
