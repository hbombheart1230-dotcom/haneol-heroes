extends GdUnitTestSuite
## 달려오는 돌진을 몸이 닿을 때까지 본다 (BotRun, 12-28). 새 판정이 없는 게임에서는 아무것도 안 바뀐다.

const PairRun := preload("res://tools/sim/ap/pair_run.gd")


func after_test() -> void:
	BotRun.ON = false
	BotRun.reset()


func _enemy() -> Enemy:
	var e: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	e.data = load("res://data/enemies/jurchen_soldier.tres")
	add_child(e)
	e.set_physics_process(false)
	return e


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/sejong.tres")
	add_child(p)
	p.set_physics_process(false)
	return p


func test_the_arm_is_both_with_only_this_switch() -> void:
	assert_bool(BotRun.ON).is_false()
	assert_that(PairRun.ARMS["run"]).is_equal({"ver": "v25", "HH_BOT_BOTH": "1", "HH_BOT_RUN": "1"})


func test_time_until_the_body_front_arrives() -> void:
	assert_float(BotRun.left_s(200.0, 0.0, 320.0, 0.0, 0.2, 40.0)).is_equal_approx(0.1, 0.001)  # 160px를 1600px/s로
	assert_float(BotRun.left_s(200.0, 0.0, 320.0, 0.05, 0.2, 40.0)).is_equal_approx(0.05, 0.001)
	assert_float(BotRun.left_s(30.0, 0.0, 320.0, 0.0, 0.2, 40.0)).is_equal(0.0)  # 벌써 닿음
	assert_float(BotRun.left_s(20.0, 0.0, 320.0, 0.1, 0.2, 40.0)).is_equal(-1.0)  # 지나간 자리


func test_nothing_is_kept_without_a_run() -> void:
	var e := _enemy()
	var p := _player()
	var inf := {"notice": 0.0, "missed": false}
	e.attack.state = EnemyAttack.State.RECOVER
	BotRun.ON = true
	assert_bool(BotRun.keep(e, e.attack, inf, p, 1.0)).is_false()
	assert_bool(BotRun.on(e.attack)).is_false()
	assert_float(BotRun.left(e.attack)).is_equal(e.attack.windup_left())
	assert_that(inf).is_equal({"notice": 0.0, "missed": false})


## 새 판정이 있는 게임에서만: 켜면 붙들고, 끄면 앞 봇처럼 놓는다. 알아채는 때는 손대지 않는다.
func test_a_running_charge_stays_seen_and_notice_is_untouched() -> void:
	var e := _enemy()
	if not (&"charge_run" in e):
		return
	var p := _player()
	var r: RefCounted = load("res://scripts/combat/charge_run.gd").new()
	r.set(&"base", Vector2(320, 0))
	r.set(&"time", 0.2)
	e.set(&"charge_run", r)
	e.attack.aim_origin = Vector2.ZERO
	e.attack.aim_dir = Vector2.RIGHT
	e.attack.state = EnemyAttack.State.RECOVER
	p.global_position = Vector2(300, 0)
	var inf := {"notice": 1.1, "missed": false}
	assert_bool(BotRun.keep(e, e.attack, inf, p, 1.0)).is_false()  # 꺼짐
	BotRun.ON = true
	assert_bool(BotRun.keep(e, e.attack, inf, p, 1.0)).is_true()
	assert_float(BotRun.left(e.attack)).is_between(0.01, 0.2)
	assert_float(inf["notice"]).is_equal(1.1)
	assert_int(BotRun.c["late"]).is_equal(1)
	p.global_position = Vector2(-200, 0)
	assert_bool(BotRun.keep(e, e.attack, inf, p, 1.0)).is_false()  # 몸이 지나간 자리
