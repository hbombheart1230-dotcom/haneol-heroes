extends GdUnitTestSuite
## 대장과 호위가 짝으로 보이게 (BossEscortWalk, 33): 기다리는 호위는 대장 곁에 서고, 칠 때 대장이 비켜선다.

var sp: EnemySpawner
var player: Player
var now := 100.0
var b: Enemy
var e: Enemy
var d: BossEscortData


func before_test() -> void:
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 200)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	var st := load("res://data/stages/manchuria_395.tres") as StageTheme
	sp.elite_data = st.elite
	sp.difficulty_mode = 1
	b = _spawn(BossModePick.apply(st.boss), Vector2.ZERO)
	d = BossEscort.data_of(b)
	e = _spawn(load("res://data/enemies/%s.tres" % d.id), Vector2(200, 60))
	e.set_meta(BossFrenzyRoar.SUMMONED, true)


func after_test() -> void:
	for c in sp.get_children():
		c.free()
	BossSim.reset_globals()
	EnemyAttack.clock = Callable()
	EnemyAttack.active_windups = 0


func _spawn(data: EnemyData, at: Vector2) -> Enemy:
	var x := sp.spawn_at(data, at)
	x.set_physics_process(false)
	x.difficulty_mode = 1
	x.target = player
	x.attack.cancel()
	x.attack.hold_left = 0.0
	return x


func test_the_spot_is_shoulder_to_shoulder_on_the_side_it_came_from() -> void:
	BossEscortWalk.call_over(e, b, now)
	var side := float(e.get_meta(BossEscortWalk.BESIDE)[1])
	var at := BossEscortWalk.spot(b.global_position, player.global_position, side, 100.0)
	assert_float(at.distance_to(Vector2(100, 0))).is_less(0.01)
	e.global_position = Vector2(-200, 60)  # 건너편으로 밀려도 기다리는 동안 쪽을 안 바꾼다
	now += 0.05
	BossEscortWalk.call_over(e, b, now)
	assert_float(float(e.get_meta(BossEscortWalk.BESIDE)[1])).is_equal(side)


## 실제 걸음 순서 (쫓기 → 성질 → 적장 행동·대형·붙기 차례)로 secs초 걷는다. 마지막 속도.
func _walk(x: Enemy, secs: float, call: bool) -> Vector2:
	var v := Vector2.ZERO
	for i in int(secs * 60.0):
		now += 1.0 / 60.0
		if call:
			BossEscortWalk.call_over(e, b, now)
		v = EnemyTraits.adjust(x, EnemySteer.chase(x, []))
		x.global_position += v / 60.0
	return v


## 열두 대장 모두: 쏘는 호위도 칼 든 호위도 대장 곁에 와서 선다. 대형 자리나 붙기 차례가 그 걸음을 덮지 않고, 영웅을 뚫지 않는다.
func test_every_escort_really_walks_to_its_commander() -> void:
	for id: String in ["hansan_1592", "myeongnyang_1597", "noryang_1598", "manchuria_395", "yodong_402", "silla_relief_400",
			"gyeongbokgung_1433", "tsushima_1419", "four_garrisons_1443", "chochungdo", "chochungdo2_garden", "mukpodo_garden"]:
		b.free()
		e.free()
		BossSim.reset_globals()
		EnemyAttack.clock = func() -> float: return now
		CommanderEngage.reset()
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		sp.elite_data = st.elite
		sp.difficulty_mode = 1
		b = _spawn(BossModePick.apply(st.boss), Vector2.ZERO)
		d = BossEscort.data_of(b)
		e = _spawn(load("res://data/enemies/%s.tres" % d.id), Vector2(60, 330))  # 영웅의 건너편
		e.set_meta(BossFrenzyRoar.SUMMONED, true)
		BossEscortWalk.call_over(e, b, now)
		var side := float(e.get_meta(BossEscortWalk.BESIDE)[1])
		var to := BossEscortWalk.place(sp, b, e, player.global_position, side, d)
		if to == Vector2.INF:
			to = BossEscortWalk.place(sp, b, e, player.global_position, -side, d)
		assert_bool(to != Vector2.INF).override_failure_message("%s 설 자리가 없다" % id).is_true()
		var near := INF
		for i in 300:
			_walk(e, 1.0 / 60.0, true)
			near = minf(near, e.global_position.distance_to(player.global_position))
		assert_float(e.global_position.distance_to(to)).override_failure_message("%s 호위가 %s에 있다 (자리 %s)" % [id, e.global_position, to]).is_less(d.beside_near + 6.0)
		assert_float(near).override_failure_message("%s 영웅을 뚫는다 %.0f" % [id, near]).is_greater(40.0)


## 대장이 멀리 물러나 있으면 (연타 뒤) 칼이 닿는 거리에서 대장 앞으로 나선다: 대장 쪽에 서고, 대장과 안 겹친다.
func test_the_escort_steps_out_in_front_of_a_far_commander() -> void:
	var reach := BossEscort.reach_of(BossEscort.source_of(e, d))
	for far: float in [reach + 20.0, reach + 100.0, reach + 250.0]:
		player.global_position = Vector2(0, far)
		for side: float in [1.0, -1.0]:
			var at := BossEscortWalk.place(sp, b, e, player.global_position, side, d)
			assert_bool(at != Vector2.INF).override_failure_message("대장까지 %.0f" % far).is_true()
			assert_float(at.distance_to(player.global_position)).is_less(reach * 0.95 + 0.01)
			assert_float(absf((at - player.global_position).angle_to(Vector2.UP))).is_less(1.0)
			assert_float(((at - b.global_position) / CommanderFormation.gap_of(e, b)).length()).is_greater(0.99)


func test_the_boss_steps_off_the_line_and_waits() -> void:
	for x in [30.0, -30.0]:
		b.global_position = Vector2(x, 100)
		e.global_position = Vector2(0, 0)
		BossEscortWalk.give_way(b, e, player.global_position, 1.1, d)
		var v := BossEscortWalk.velocity_of(b)
		assert_float(signf(v.x)).is_equal(signf(x))
		assert_float(v.length()).is_greater(1.0)
		b.global_position += v.normalized() * (d.yield_px + 1.0)
		assert_bool(BossEscortWalk.velocity_of(b) == Vector2.ZERO).is_true()
	now += 1.2
	assert_bool(BossEscortWalk.velocity_of(b) == Vector2.INF).is_true()


## 진짜 길 (BossEscort.tick): 큰 공격 동안 곁으로 부르고, 빈틈에 치는 순간 대장이 비켜선다.
func test_the_whole_turn() -> void:
	var a := b.attack
	a.state = EnemyAttack.State.WINDUP
	var big: EnemyAttackData = null
	for p: EnemyAttackData in b.data.patterns:
		if BigHit.is_big(p) and not BossEscort.controls(p) and p.marks == null and big == null:
			big = p
	assert_object(big).is_not_null()
	a.data = big.duplicate()
	a.data.follow_up = null
	a._timer = 0.5
	BossEscort.tick(b, sp)
	assert_bool(e.has_meta(BossEscortWalk.BESIDE)).is_true()
	assert_bool(b.has_meta(BossEscortWalk.YIELD)).is_false()
	a.state = EnemyAttack.State.RECOVER
	a._since_strike = 0.2
	e.global_position = Vector2(100, 40)
	BossEscort.tick(b, sp)
	assert_int(e.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_bool(b.has_meta(BossEscortWalk.YIELD)).is_true()
	var f := BossFrame.of(b)
	BossFrameStep.tick(b, f)  # 회복 중에 끼어들어도 비켜서기가 취소되지 않고, 회복이 끝나면 제 옆걸음 대신 비켜선다
	a.state = EnemyAttack.State.READY
	BossFrameStep.tick(b, f)
	assert_bool(b.has_meta(BossFrameStep.STEP)).is_false()
	var from := b.global_position
	var way := BossEscortWalk.off_line(from, e.global_position, player.global_position)
	assert_float(_walk(b, 0.8, false).length()).is_less(1.0)  # 비켜선 뒤 거기 선다
	assert_float((b.global_position - from).dot(way)).is_greater(d.yield_px * 0.8)
