extends GdUnitTestSuite
## 적장 행동 (메인 12-20): CommanderMoves 등급·행·읽기 차례(반응 → 티 → 행동)·벌주기 틈·영웅 계기, CommanderMovesActs 벌주기·작은 공격·사거리 끝.

var _now := 0.0


func before_test() -> void:
	_now = 10.0
	EnemyAttack.clock = func() -> float: return _now
	CommanderMoves.reset()
	CommanderMovesActs.reset()


func after_test() -> void:
	EnemyAttack.clock = Callable()
	CommanderMoves.override = null
	CommanderMoves.reset()


func _data(on: bool) -> CommanderMovesData:
	var d := (load(CommanderMoves.PATH) as CommanderMovesData).duplicate(true) as CommanderMovesData
	d.on = on
	CommanderMoves.override = d
	return d


func _atk(windup: float = 0.8) -> EnemyAttackData:
	var a := EnemyAttackData.new()
	a.kind = EnemyAttackData.Kind.SLAM
	a.windup = windup
	a.cooldown = 2.0
	a.damage = 10
	return a


func _enemy(elite: bool, mid: bool = false, boss: bool = false, mode: int = 0) -> Enemy:
	var e: Enemy = auto_free(Enemy.new())
	e.data = EnemyData.new()
	e.data.is_elite = elite
	e.data.is_boss = boss
	if mid:
		e.data.boss_feel = BossFeelData.new()
	e.data.attack = _atk()
	e.attack = EnemyAttack.new(e.data.attack)
	e.ai_seed = 11
	e.difficulty_mode = mode
	return e


func test_tiers_and_switch() -> void:
	_data(true)
	assert_int(CommanderMoves.tier_of(_enemy(true))).is_equal(CommanderMoves.Tier.ELITE)
	assert_int(CommanderMoves.tier_of(_enemy(true, true))).is_equal(CommanderMoves.Tier.MID)
	assert_int(CommanderMoves.tier_of(_enemy(false, false, true))).is_equal(CommanderMoves.Tier.BOSS)
	assert_int(CommanderMoves.tier_of(_enemy(false))).is_equal(CommanderMoves.Tier.NONE)
	assert_bool(CommanderMoves.handles(_enemy(true))).is_true()
	assert_bool(CommanderMoves.handles(_enemy(false))).is_false()
	_data(false)
	assert_bool(CommanderMoves.handles(_enemy(true))).is_false()


## 기본 = 지금 (파일 값 꺼짐): 스위치를 안 고르면 예전 적장 그대로.
func test_default_is_now() -> void:
	assert_bool((load(CommanderMoves.PATH) as CommanderMovesData).on).is_false()


## 행 9개. 보통은 가볍게 (C 끔, 정예 A 끔), 어려움·지옥은 세게, 대장은 약하게 (사용자 12-20).
func test_rows_by_tier_and_mode() -> void:
	var d := _data(true)
	assert_int(d.rows.size()).is_equal(9)
	for t in 3:
		assert_float(d.row(t, 0).c_share).is_equal(0.0)
		assert_float(d.row(t, 2).d_miss).is_less_equal(d.row(t, 0).d_miss)
		assert_float(d.row(t, 2).b_wait).is_less_equal(d.row(t, 0).b_wait)
	assert_bool(d.row(0, 0).a_on).is_false()
	var boss_n := d.row(2, 0)
	for t in 2:  # 대장 보통 < 표의 가장 약한 칸
		assert_float(boss_n.d_miss).is_greater(d.row(t, 0).d_miss)
		assert_float(boss_n.b_wait).is_greater(d.row(t, 0).b_wait)
		assert_float(boss_n.a_cooldown).is_greater_equal(6.0)
		assert_float(boss_n.a_miss).is_greater_equal(0.5)
	for m in [1, 2]:  # 대장 어려움·지옥 = 중장보다 한 칸 약하게, 작은 공격·다가가기 없음
		var b := d.row(2, m)
		var mid := d.row(1, m)
		assert_float(b.d_miss).is_greater(mid.d_miss)
		assert_float(b.a_cooldown).is_greater(mid.a_cooldown)
		assert_float(b.b_wait).is_greater(mid.b_wait)
		assert_float(b.c_share).is_less_equal(mid.c_share)
		assert_bool(b.d_approach or b.d_small or b.b_small).is_false()


## 읽기 차례: 반응 0.2~0.35 → 티 0.12~0.18 (몸 낮춤) → GO 한 번 → DONE. 정해진 값.
func test_stage_react_tell_go() -> void:
	_data(true)
	var e := _enemy(true)
	var at := _now
	assert_int(CommanderMoves.stage(e, &"k", at, 0.0, 1)).is_equal(CommanderMoves.Stage.WAIT)
	var m: Array = e.get_meta(&"k")
	assert_float(float(m[1])).is_between(0.2, 0.35)
	assert_float(float(m[2])).is_between(0.15, 0.2)
	_now = at + float(m[1]) + 0.01
	assert_int(CommanderMoves.stage(e, &"k", at, 0.0, 1)).is_equal(CommanderMoves.Stage.TELL)
	_now += 0.07
	var sq := CommanderMoves.tell_squash(e)
	assert_float(sq.y).is_less(0.85)  # 확 낮춤 (앞 30%) 뒤 버팀
	_now = at + float(m[1]) + float(m[2]) + 0.01
	assert_int(CommanderMoves.stage(e, &"k", at, 0.0, 1)).is_equal(CommanderMoves.Stage.GO)
	assert_int(CommanderMoves.stage(e, &"k", at, 0.0, 1)).is_equal(CommanderMoves.Stage.DONE)
	assert_vector(CommanderMoves.tell_squash(e)).is_equal(Vector2.ONE)
	var e2 := _enemy(true)
	CommanderMoves.stage(e2, &"k", at, 0.0, 1)
	assert_array((e2.get_meta(&"k") as Array).slice(0, 4)).is_equal((e.get_meta(&"k") as Array).slice(0, 4))  # 같은 씨앗·계기 = 같은 반응·티·놓침


## 놓침 몫: 1이면 늘 놓침, 0이면 (예고 없을 때) 안 놓침. 대략 몫만큼.
func test_stage_miss_share() -> void:
	_data(true)
	var e := _enemy(true)
	assert_int(CommanderMoves.stage(e, &"k", 1.0, 1.0, 1)).is_equal(CommanderMoves.Stage.DROP)
	var dropped := 0
	for i in 400:
		var at := 20.0 + i * 0.37
		_now = at
		if CommanderMoves.stage(e, &"m", at, 0.4, 2) == CommanderMoves.Stage.DROP:
			dropped += 1
	assert_int(dropped).is_between(110, 210)


## 벌주기 틈: 새로면 적장 모두 함께 1.2초에 하나, 지금이면 늘 됨. 시계가 되돌아가면(새 판) 막지 않음.
func test_shared_punish_gap() -> void:
	_data(false)
	assert_bool(CommanderMoves.take_punish()).is_true()
	assert_bool(CommanderMoves.take_punish()).is_true()
	_data(true)
	assert_bool(CommanderMoves.take_punish()).is_true()
	_now += 0.5
	assert_bool(CommanderMoves.take_punish()).is_false()
	_now += 0.8
	assert_bool(CommanderMoves.take_punish()).is_true()
	_now = 1.0
	assert_bool(CommanderMoves.take_punish()).is_true()


## 영웅 계기: 켜진 동안 처음 본 시각 그대로, 꺼지면 -1, 아무도 못 본 틈(0.25초 넘게)이면 새 계기.
func test_cue_at() -> void:
	var holder: Node = auto_free(Node.new())
	assert_float(CommanderMoves.cue_at(holder, &"c", false)).is_equal(-1.0)
	assert_float(CommanderMoves.cue_at(holder, &"c", true)).is_equal(10.0)
	_now = 10.2
	assert_float(CommanderMoves.cue_at(holder, &"c", true)).is_equal(10.0)
	_now = 10.6
	assert_float(CommanderMoves.cue_at(holder, &"c", true)).is_equal(10.6)
	assert_float(CommanderMoves.cue_at(holder, &"c", false)).is_equal(-1.0)


## 벌주기: 쉬는 중이면 대기를 줄이고 작은 공격으로 (대장은 바꾸지 않음, 이어치기 중엔 안 함).
func test_punish_small_swap() -> void:
	_data(true)
	var e := _enemy(true)
	var big := e.data.attack
	var small := _atk(0.4)
	small.set_meta(CommanderKit.SMALL, true)
	e.attack.set_patterns([big, small])
	e.attack.data = big
	e.attack._cooldown = 2.0
	assert_bool(CommanderMovesActs.punish(e, 0.3, true)).is_true()
	assert_float(e.attack.cooldown_left()).is_equal_approx(0.3, 0.001)
	assert_object(e.attack.data).is_same(small)
	var b := _enemy(false, false, true)
	b.attack.set_patterns([b.data.attack, small])
	b.attack.data = b.data.attack
	b.attack._cooldown = 2.0
	assert_bool(CommanderMovesActs.punish(b, 0.3, true)).is_false()
	assert_float(b.attack.cooldown_left()).is_equal_approx(0.3, 0.001)
	assert_object(b.attack.data).is_same(b.data.attack)


## 작은 공격 표시: CommanderKit이 만든 작은 공격에 SMALL.
func test_kit_marks_small() -> void:
	var td := CommanderKit.data()
	var big := _atk(1.0)
	assert_bool(CommanderKit.make_small(big, td).has_meta(CommanderKit.SMALL)).is_true()
	assert_bool(CommanderKit.mark_small(big, td).has_meta(CommanderKit.SMALL)).is_true()
	assert_bool(big.has_meta(CommanderKit.SMALL)).is_false()


## C 사거리 끝: 거리 안이면 바깥, 밖이면 둘레를 천천히 (0.4배).
func test_hold_dir() -> void:
	var out := CommanderMovesActs.hold_dir(Vector2(100, 0), Vector2.ZERO, 150.0, 1.0)
	assert_vector(out).is_equal_approx(Vector2.RIGHT, Vector2.ONE * 0.001)
	var around := CommanderMovesActs.hold_dir(Vector2(200, 0), Vector2.ZERO, 150.0, 1.0)
	assert_float(around.length()).is_equal_approx(0.4, 0.001)
	assert_float(absf(around.dot(Vector2.RIGHT))).is_less(0.001)


## 스위치 지금이면 tick은 chase 그대로 (예전 적장).
func test_tick_off_passthrough() -> void:
	_data(false)
	var e := _enemy(true)
	assert_vector(CommanderMoves.tick(e, Vector2(3, 4))).is_equal(Vector2(3, 4))


## A 옆걸음: 바깥에서 35도 돌림, 바깥 몫은 cos 35도 남음, 쪽은 정해진 값.
func test_side_step() -> void:
	var a := CommanderMovesActs.side_step(Vector2.RIGHT, 35.0, 2)
	var b := CommanderMovesActs.side_step(Vector2.RIGHT, 35.0, 3)
	assert_float(a.dot(Vector2.RIGHT)).is_equal_approx(cos(deg_to_rad(35.0)), 0.001)
	assert_float(a.y * b.y).is_less(0.0)
	assert_vector(CommanderMovesActs.side_step(Vector2.RIGHT, 35.0, 2)).is_equal(a)
