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
		assert_object(f.frenzy_pull).override_failure_message(b).is_not_null()
		assert_int(int(f.frenzy_pull.kind)).override_failure_message(b).is_equal(int(EnemyAttackData.Kind.PULL))
		if f.frame:  # 기술 4개 (12-13): 광폭 밀기 없음 (밀치기는 어려움·지옥 뽑기로). 와키자카 광폭 끌기 = ② 갈고리, 갈로한은 올가미 던지기 그대로
			assert_object(f.frenzy_push).is_null()
			var want := {"waegun_commander": "갈고리 당기기", "jurchen_chieftain": ""}  # 갈다합은 갈고리 창 뽑기 파일 (이름표 없음), 갈로한·오이당은 제 끌기 그대로
			if want.has(b):
				assert_str(f.frenzy_pull.move_name).override_failure_message(b).is_equal(want[b])
		else:
			assert_object(f.frenzy_push).override_failure_message(b).is_not_null()
			assert_float(f.frenzy_push.push_distance).override_failure_message(b).is_greater(0.0)
		for a: EnemyAttackData in [f.frenzy_push, f.frenzy_pull].filter(func(x: EnemyAttackData) -> bool: return x != null):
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


## 같은 종류 연속 금지 (test_boss_sim 'same attack twice', 18.4 12-07): 바로 전과 같은 종류의 밀기·당기기는 걸지 않는다.
func test_same_kind_is_skipped() -> void:
	var push := EnemyAttackData.new()
	push.kind = EnemyAttackData.Kind.CHARGE
	var pull := EnemyAttackData.new()
	pull.kind = EnemyAttackData.Kind.PULL
	assert_bool(BossFrenzyShove.same_kind(push, int(EnemyAttackData.Kind.CHARGE))).is_true()
	assert_bool(BossFrenzyShove.same_kind(push, int(EnemyAttackData.Kind.CHARGE) + 100)).is_true()  # 뛰어드는 꼴도 같은 종류
	assert_bool(BossFrenzyShove.same_kind(pull, int(EnemyAttackData.Kind.CHARGE))).is_false()
	assert_bool(BossFrenzyShove.same_kind(push, -1)).is_false()  # 바로 전 공격 없음
	assert_bool(BossFrenzyShove.same_kind(null, 2)).is_false()


## 끼워 둔 밀기가 안 나간 채 쓰러짐·기절이 오면 원래 공격으로 (19.2c 합치기, Codex 192c3): 쓰러짐이 끝나자마자 나가지 않게.
func test_drop_restores_unfired_shove() -> void:
	var e: Enemy = auto_free(Enemy.new())
	var orig := EnemyAttackData.new()
	var shove := EnemyAttackData.new()
	var a := EnemyAttack.new(orig)
	e.attack = a
	a.data = shove
	e.set_meta(BossFrenzyShove.SWAPPED, shove)
	e.set_meta(BossFrenzyShove.BEFORE, orig)
	BossFrenzyShove.drop(e)
	assert_object(a.data).is_same(orig)
	assert_bool(e.has_meta(BossFrenzyShove.SWAPPED)).is_false()
	a.data = EnemyAttackData.new()  # 이미 나가 다른 공격으로 바뀌었으면 표만 지운다
	e.set_meta(BossFrenzyShove.SWAPPED, shove)
	e.set_meta(BossFrenzyShove.BEFORE, orig)
	var now := a.data
	BossFrenzyShove.drop(e)
	assert_object(a.data).is_same(now)
	assert_bool(e.has_meta(BossFrenzyShove.BEFORE)).is_false()
