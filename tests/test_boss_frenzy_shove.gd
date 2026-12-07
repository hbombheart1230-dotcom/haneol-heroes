extends GdUnitTestSuite
## 광폭 밀고 당기기 (BossFrenzyShove, 사용자 12-08): 붙으면 밀기·멀면 당기기·사이면 없음, 친 뒤 자리 잡을 틈, 기절 없음.

const BOSSES := ["waegun_commander", "boss_general", "jurchen_chieftain", "cc_frog"]


func test_pick_by_distance() -> void:
	var push := EnemyAttackData.new()
	var pull := EnemyAttackData.new()
	assert_object(BossFrenzyShove.pick(120.0, push, pull, 200.0, 300.0)).is_same(push)
	assert_object(BossFrenzyShove.pick(420.0, push, pull, 200.0, 300.0)).is_same(pull)
	assert_object(BossFrenzyShove.pick(250.0, push, pull, 200.0, 300.0)).is_null()
	assert_object(BossFrenzyShove.pick(120.0, null, pull, 200.0, 300.0)).is_null()


func test_settled_copy_keeps_source() -> void:
	var s := EnemyAttackData.new()
	s.cooldown = 3.0
	var c := BossFrenzyShove.settled(s, 1.2)
	assert_float(c.cooldown).is_equal(1.2)
	assert_float(s.cooldown).is_equal(3.0)
	assert_float(BossFrenzyShove.settled(s, 0.0).cooldown).is_equal(3.0)


## 1장 우두머리 넷: 밀기 하나·당기기 하나씩, 기절 없음, 예고는 읽힘 선 0.8초 이상, 5초마다 (사용자 12-07).
func test_chapter1_bosses_have_push_and_pull() -> void:
	for b in BOSSES:
		var d: EnemyData = load("res://data/enemies/%s.tres" % b)
		var f := d.boss_feel
		assert_object(f.frenzy_push).override_failure_message(b).is_not_null()
		assert_object(f.frenzy_pull).override_failure_message(b).is_not_null()
		assert_float(f.frenzy_push.push_distance).override_failure_message(b).is_greater(0.0)
		assert_int(int(f.frenzy_pull.kind)).override_failure_message(b).is_equal(int(EnemyAttackData.Kind.PULL))
		for a: EnemyAttackData in [f.frenzy_push, f.frenzy_pull]:
			assert_float(a.windup).override_failure_message(b).is_greater_equal(0.8)
			assert_float(a.root_time).override_failure_message(b).is_equal(0.0)
		assert_float(f.frenzy.shove_every).is_equal(5.0)  # 사용자 12-07: 5초마다로 약하게 (느낌용, 난이도 손잡이 아님)
		assert_float(f.frenzy.shove_enter_mult).is_equal(0.0)


func test_big_copy_scales_reach_only() -> void:
	var s := EnemyAttackData.new()
	s.push_distance = 200.0
	s.radius = 100.0
	s.damage = 12
	s.windup = 0.9
	var c := BossFrenzyShove.big(s, 1.8)
	assert_float(c.push_distance).is_equal_approx(360.0, 0.01)
	assert_float(c.radius).is_equal_approx(140.0, 0.01)
	assert_int(c.damage).is_equal(12)
	assert_float(c.windup).is_equal(0.9)
	assert_float(s.push_distance).is_equal(200.0)
