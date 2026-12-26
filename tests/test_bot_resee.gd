extends GdUnitTestSuite
## 봇 23 조각 (12-26): 받아치기 자세(HitCounter)가 반격으로 바뀌면 봇도 새 예고로 본다 (BotEyes.RESEE). 끄면 앞 봇 그대로.

const Rig := preload("res://tests/boss_check_windows_rig.gd")

var rig: Rig
var _on: bool
var _p: Dictionary
var _c: Dictionary


func before_test() -> void:
	rig = Rig.new()
	rig.setup(self)
	_on = BotEyes.RESEE
	_p = BotHands.P
	_c = BotMetrics._c
	BotMetrics._c = {"seen": 0, "missed": 0, "panic": 0}  # 판을 안 여는 시험: 셈 칸만
	BotHands.P = BotProfile.of("human").duplicate()
	BotHands.P["offscreen"] = true
	BotEyes.reset()


func after_test() -> void:
	BotEyes.RESEE = _on
	BotHands.P = _p
	BotMetrics._c = _c
	BotEyes.reset()
	Rig.teardown()


func _stance() -> EnemyAttackData:
	var s := EnemyAttackData.new()
	s.kind = EnemyAttackData.Kind.CONE
	s.windup = 1.2
	s.trigger_range = 9999.0
	s.damage = 5
	var c := s.duplicate() as EnemyAttackData
	c.windup = 0.35
	c.radius = 200.0
	s.on_hit_counter = c
	return s


func _seen_after_counter(on: bool, hit: bool) -> Dictionary:
	BotEyes.RESEE = on
	BotEyes.reset()
	var sim := BossSim.new(self)
	sim.player = rig.player
	var b := rig.boss()
	b.attack.set_patterns([_stance()])
	b.attack.last_kind = -1
	assert_bool(b.attack.begin_windup(b.global_position, rig.player)).is_true()
	var serial := b.attack.windup_serial
	BotEyes.update(sim, [b], 1.0)
	if hit:
		b.health.damage(10)
		assert_int(b.attack.windup_serial).is_equal(serial + 1)  # 반격으로 넘어갔다
	BotEyes.update(sim, [b], 2.0)
	return BotEyes._info[b.attack]


func test_counter_is_seen_anew() -> void:
	var old := _seen_after_counter(false, true)
	assert_float(float(old["seen"])).is_equal(1.0)  # 앞 봇: 자세를 본 때 그대로
	var now := _seen_after_counter(true, true)
	assert_float(float(now["seen"])).is_equal(2.0)
	assert_float(float(now["notice"])).is_greater_equal(2.25)  # 반격에 새로 반응한다
	assert_int(int((now["serial"] as Array)[1])).is_equal(1)


func test_a_stance_left_alone_stays_the_same_sight() -> void:
	assert_float(float(_seen_after_counter(true, false)["seen"])).is_equal(1.0)


func test_off_unless_asked() -> void:
	assert_str(BotVersion.pick("", "HH_BOT_RESEE", true, true)).is_equal("")
