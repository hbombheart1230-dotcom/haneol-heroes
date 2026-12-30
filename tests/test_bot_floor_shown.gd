extends GdUnitTestSuite
## 봇 22.1 (12-26): 늦게 뜬 바닥을 치기까지 잊지 않는다 (BotFloorShown). 끄면 앞 봇 그대로, 되감기가 없는 예고와 보통·지옥에서는 켜도 같다.

const DT := 1.0 / 60.0
const HERO := Vector2(250, 0)  ## 돌진 길 한가운데

var _on: bool
var _p: Dictionary


func before_test() -> void:
	_on = BotFloorShown.ON
	_p = BotHands.P
	BotHands.P = BotProfile.of("human").duplicate()
	BotHands.P["pose_learn"] = 0.1
	BotPose.reset()


func after_test() -> void:
	BotFloorShown.ON = _on
	BotHands.P = _p
	BotPose.reset()


func _hero() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.global_position = HERO
	return p


func _charge(level: int, hold: float, windup := 0.85) -> EnemyAttack:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CHARGE
	d.windup = windup
	d.length = 380.0
	d.width = 90.0
	var a := EnemyAttack.new(d)
	a.tell_level = level
	a.late_hold = hold
	return a


## 예고 하나를 끝까지: 틱마다 [바닥을 아는가, 맞을 자리로 보나, 게임이 바닥을 그리나]. stall = 예고 시계가 느려지는 몫 (CommanderTurn.stagger와 같은 식), stretch_at = 이 초에 예고를 늘린다.
func _run(on: bool, a: EnemyAttack, stall := 0.0, delay := 0.3, stretch_at := -1.0) -> Array:
	BotFloorShown.ON = on
	var p := _hero()
	a.begin_windup(Vector2.ZERO, p)
	var inf := {"a": a, "e": null, "serial": [1, 0], "delay": delay, "edge": 1.0, "pose": {"m": 0.0, "turn": deg_to_rad(40.0), "far": 1.0, "late": 0.0}}  # 몸짓 어림은 40도 틀렸다
	var out := []
	var now := 5.0
	while a.state == EnemyAttack.State.WINDUP and out.size() < 400:
		BotFloorShown.tick(inf, a, now)
		out.append([BotEyes.floor_known(inf, now), BotEyes.believes_hit(inf, HERO, now), TellShowData.get_default().floor_visible(a, a.tell_level)])
		if stall > 0.0 and a.windup_ratio() < 0.85:
			a._timer += DT * stall
		if stretch_at > 0.0 and absf(now - 5.0 - stretch_at) < DT * 0.5:
			a._timer = 0.95
		a.tick(DT, Vector2.ZERO, p)
		now += DT
	return out


func _known(run: Array) -> Array:
	return run.map(func(x: Array) -> bool: return x[0])


func test_floor_stays_known_while_the_ring_is_held_full() -> void:
	for hold: float in [0.2, 0.25, 0.3]:
		var old := _run(false, _charge(1, hold))
		var now := _run(true, _charge(1, hold))
		var first := _known(now).find(true)
		assert_int(first).is_greater(0)
		assert_int(_known(old).slice(first).count(false)).is_greater(3)  # 앞 봇: 알다가 잊는다
		assert_int(first).is_equal(_known(old).find(true))  # 앞 봇보다 먼저 알지는 않는다
		assert_int(_known(now).slice(first).count(false)).is_equal(0)  # 한 번 알면 칠 때까지
		assert_int(now.slice(first).filter(func(x: Array) -> bool: return not x[1]).size()).is_equal(0)  # 틀린 어림으로 돌아가 '안 맞는다'고 보지 않는다
		assert_int(old.slice(first).filter(func(x: Array) -> bool: return not x[1]).size()).is_greater(3)


## 반응이 0.4초보다 느린 손도, 쥔 동안까지 더해 반응만큼 봤으면 안다.
func test_slow_eyes_count_the_hold_too() -> void:
	assert_int(_known(_run(false, _charge(1, 0.3), 0.0, 0.5)).count(true)).is_equal(0)
	var n := _known(_run(true, _charge(1, 0.3), 0.0, 0.5)).count(true) * DT
	assert_float(n).is_between(0.15, 0.25)  # 0.7초 보임 − 반응 0.5


## 되감기가 없는 예고, 처음부터 보이는 보통, 끝까지 안 보이는 지옥: 켜도 한 틱도 안 다르다.
func test_nothing_else_changes() -> void:
	for level in 3:
		for w: float in [0.35, 0.61, 0.7, 0.85, 1.2]:
			for d: float in [0.2, 0.27, 0.333, 0.4]:
				assert_array(_known(_run(true, _charge(level, 0.0, w), 0.0, d))).is_equal(_known(_run(false, _charge(level, 0.0, w), 0.0, d)))
	for level: int in [0, 2]:
		assert_array(_run(true, _charge(level, 0.3))).is_equal(_run(false, _charge(level, 0.3)))


## 대형이 예고 시계를 늦춰도 (CommanderTurn.stagger) 바닥을 본 시간은 진짜 시간이다.
func test_slowed_ring_counts_real_time() -> void:
	var run := _run(true, _charge(1, 0.0, 1.3), 0.8)
	var seen := run.map(func(x: Array) -> bool: return x[2]).find(true)
	var known := _known(run).find(true)
	assert_float((known - seen) * DT).is_between(0.28, 0.34)
	assert_int(_known(_run(false, _charge(1, 0.0, 1.3), 0.8)).find(true)).is_greater(known + 5)


## 예고가 다시 길어져 바닥이 숨으면 (필살의 가짜 다리) 새로 뜰 때까지 모른다: 안 그려진 바닥을 알지 않는다.
func test_hidden_again_means_unknown_again() -> void:
	var run := _run(true, _charge(1, 0.0), 0.0, 0.2, 0.75)
	assert_int(run.filter(func(x: Array) -> bool: return x[0] and not x[2]).size()).is_equal(0)
	assert_int(_known(run).count(true)).is_greater(0)


func test_version_221_is_22_plus_this_one() -> void:
	assert_str(BotHands.base_of("v221persona7")).is_equal("persona7")
	assert_str(BotHands.base_of("v22persona7")).is_equal("persona7")
	assert_str(BotVersion.pick("", "HH_BOT_SHOWN", true, true)).is_equal("1")
	assert_str(BotVersion.pick("", "HH_BOT_SHOWN", true, false)).is_equal("")
	assert_str(BotVersion.pick("0", "HH_BOT_SHOWN", true, true)).is_equal("0")
	for k: String in BotVersion.AT_22:
		assert_str(BotVersion.pick("", k, true, true)).is_equal(BotVersion.pick("", k, true, false))
	assert_dict(preload("res://tools/sim/ap/pair_run.gd").ARMS["bot221"]).is_equal({"ver": "v221"})
