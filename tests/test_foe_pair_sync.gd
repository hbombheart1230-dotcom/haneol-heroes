extends GdUnitTestSuite
## 협공의 새 뼈대 (메인 12-26, FoePairSync): 적장 둘의 원래 공격의 때와 자리를 맞춘다. 아무도 기다리지 않고, 걸을 자리가 늘 남는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0

var player: Player
var sp: EnemySpawner
var sync: FoePairSync
var a: Enemy
var b: Enemy


func before_test() -> void:
	BossSim.reset_globals()
	FoeHunt.stop()
	FoePairSync.sim_on = true
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	h.max = 9999
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	sync = FoePairSync.attach(sp)
	sync.set_physics_process(false)


func after_test() -> void:
	FoePairSync.sim_on = false
	BossSim.reset_globals()


func _attack(kind: EnemyAttackData.Kind, windup: float) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = kind
	d.windup = windup
	d.trigger_range = 400.0
	d.length = 420.0
	d.width = 90.0
	d.radius = 90.0
	d.damage = 10
	return d


func _foe(at: Vector2, mode: int, d: EnemyAttackData) -> Enemy:
	sp.difficulty_mode = mode
	var e := sp.spawn_at(load("res://data/enemies/waegun_captain.tres") as EnemyData, at)
	e.set_physics_process(false)
	e.attack.set_patterns([d])
	e.attack.data = d
	e.attack._cooldown = 0.0
	return e


func _duo(mode: int, wind_b: float = 0.9) -> void:
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sync._end()
	sync._since = {}
	sync._serials = {}
	sync._worn = {}
	sync._owed = {}
	for k: String in sync.counts:
		sync.counts[k] = 0
	player.global_position = Vector2.ZERO
	player.velocity = Vector2.ZERO
	a = _foe(Vector2(0, -200), mode, _attack(EnemyAttackData.Kind.THRUST, 0.9))
	b = _foe(Vector2(240, 0), mode, _attack(EnemyAttackData.Kind.SLAM, wind_b))


func _begin() -> void:
	sync.tick(DT)
	assert_bool(a.attack.begin_windup(a.global_position, player)).is_true()
	EnemyActions.on_windup(a)
	a.attack.late_hold = 0.0


## 둘이 친 때 [ㄱ, ㄴ] (안 쳤으면 -1).
func _strikes(secs: float) -> Array:
	var at := [-1.0, -1.0]
	var was := [a.attack.strikes, b.attack.strikes]
	var t := 0.0
	while t < secs:
		sync.tick(DT)
		t += DT
		for i in 2:
			var e: Enemy = [a, b][i]
			if e.attack.state == EnemyAttack.State.WINDUP:
				e.attack.tick(DT, e.global_position, player)
			if at[i] < 0.0 and e.attack.strikes > was[i]:
				at[i] = t
	return at


## 난이도마다 짝은 앞 적장이 친 뒤 정한 초에 친다. 예고 길이는 원래 공격 그대로.
func test_the_second_lands_a_set_time_after_the_first() -> void:
	for mode in 3:
		_duo(mode)
		_begin()
		var at := _strikes(3.0)
		assert_int(sync.counts.go).override_failure_message("난이도 %d %s" % [mode, sync.counts]).is_equal(1)
		assert_float(at[1] - at[0]).override_failure_message("난이도 %d: %s" % [mode, at]).is_equal_approx(sync.data.gaps[mode], 0.06)
		assert_float(b.attack._windup_total).is_equal_approx(TellShowData.get_default().windup_for(b.attack.data, b.attack.tell_level), 0.001)


## 짝이 쉬는 중이면 기다리게 하지 않는다: 협공은 그냥 없고, 쉬는 시간도 멈춤도 안 바뀐다.
func test_no_combo_when_the_other_is_not_ready() -> void:
	_duo(2)
	b.attack._cooldown = 30.0
	_begin()
	assert_float(_strikes(3.0)[1]).is_equal(-1.0)
	assert_int(sync.counts.go).is_equal(0)
	assert_int(sync.counts.cool).is_equal(1)
	assert_float(b.attack._cooldown).is_equal(30.0)
	assert_float(b.attack.hold_left).is_equal(0.0)


## 지옥은 넓은 쪽을 막고 좁은 쪽은 비운다. 어려움은 걷던 쪽을 겨눈다. 보통은 선 자리.
func test_aim_by_difficulty() -> void:
	_duo(0)
	_begin()
	_strikes(0.88)
	assert_vector(b.attack.target_point).is_equal_approx(Vector2.ZERO, Vector2.ONE)
	_duo(1)
	player.velocity = Vector2(-200, 0)
	_begin()
	_strikes(0.88)
	assert_float(b.attack.target_point.x).is_less(-40.0)
	var was := sp.arena_rect
	sp.arena_rect = Rect2(-600, -600, 760, 1200)  # 오른쪽이 좁다 (160)
	_duo(2)
	_begin()
	_strikes(0.88)
	assert_int(sync.counts.go).override_failure_message(str(sync.counts)).is_equal(1)
	assert_float(b.attack.target_point.x).is_less(-40.0)
	assert_bool(b.attack.contains(Vector2(70, 0))).override_failure_message("좁은 쪽은 비어 있다").is_false()
	sp.arena_rect = was


## 걸어 나갈 자리가 없으면 한 번 늦추고 (늦춰서 자리가 나면 한다), 그래도 없으면 안 한다.
func test_no_combo_without_a_way_out() -> void:
	var was := sp.arena_rect
	sp.arena_rect = Rect2(-30, -600, 60, 660)  # 좌우 벽
	_duo(0)  # 보통: 0.3초 늦추면 앞 것이 친 뒤에 예고가 떠서 뒤로 걸을 수 있다
	_begin()
	_strikes(3.0)
	assert_int(sync.counts.late).override_failure_message(str(sync.counts)).is_equal(1)
	_duo(2)  # 지옥: 늦춰도 겹치고 비울 쪽이 없다
	_begin()
	_strikes(3.0)
	assert_int(sync.counts.go).is_equal(0)
	assert_int(sync.counts.room).override_failure_message(str(sync.counts)).is_equal(1)
	sp.arena_rect = was


## 같은 짝은 every초에 한 번. 예전 협공은 새 뼈대가 켜지면 서지 않는다.
func test_same_two_wait_and_the_old_combo_is_off() -> void:
	_duo(1)
	_begin()
	_strikes(2.0)
	assert_int(sync.counts.go).is_equal(1)
	a.attack.state = EnemyAttack.State.READY
	b.attack.state = EnemyAttack.State.READY
	b.attack._cooldown = 0.0
	_begin()
	_strikes(2.0)
	assert_int(sync.counts.go).is_equal(1)
	var pairs := FoePairs.attach(sp)
	assert_bool(pairs.open()).is_false()
	FoePairSync.sim_on = false
	assert_bool(pairs.open()).is_true()


## 자리 셈: 좁은 길에서 도형이 길을 다 덮으면 거짓, 옆이 열리면 참.
func test_room() -> void:
	var one := EnemyAttack.new(_attack(EnemyAttackData.Kind.SLAM, 0.9))
	LandingRead._nail(one, Vector2(0, -100), Vector2.ZERO)
	assert_bool(FoePairRoom.can_leave(null, Vector2.ZERO, 250.0, [[one, 0.9, 0.35]], 10.0)).is_true()
	assert_bool(FoePairRoom.can_leave(null, Vector2.ZERO, 50.0, [[one, 0.9, 0.35]], 10.0)).is_false()
	assert_bool(FoePairRoom.can_leave(null, Vector2.ZERO, 50.0, [[one, 0.9, 0.35]], 10.0, 150.0)).is_true()
	assert_float(FoePairRoom.exit_px(null, one, Vector2.ZERO, Vector2.RIGHT, 0.0)).is_between(90.0, 104.0)


## 진짜 정예 (큰 것과 작은 것이 같은 꼴)는 한 번 친 뒤에도 짝이 된다. 끊기면 제 차례의 공격으로 돌아온다.
func test_a_real_elite_pairs_again_after_its_first_strike() -> void:
	_duo(1)
	b.free()
	b = _foe(Vector2(120, 60), 1, _attack(EnemyAttackData.Kind.SLAM, 0.9))
	var big := _attack(EnemyAttackData.Kind.SLAM, 0.9)
	var small := _attack(EnemyAttackData.Kind.SLAM, 0.6)
	big.min_range = 9999.0  # 큰 것은 지금 못 쓴다: 바로 앞에 친 작은 것과 같은 꼴만 남는다
	b.attack.set_patterns([big, small])
	b.attack.data = small
	b.attack._pattern_index = 1
	b.attack.last_kind = EnemyAttackData.Kind.SLAM
	b.attack.set_meta(BossPatternPicker.HEAD, big)
	assert_bool(FoePairPick.again(b.attack, small)).is_false()
	assert_bool(FoePairPick.again(b.attack, big)).is_true()
	_begin()
	var t := 0.0
	while not sync.tied and t < 2.0:
		sync.tick(DT)
		a.attack.tick(DT, a.global_position, player)
		t += DT
	assert_bool(sync.tied).override_failure_message(str(sync.counts)).is_true()
	assert_object(b.attack.data).is_same(small)
	b.attack.cancel()
	sync.tick(DT)
	assert_int(sync.counts.lost).is_equal(1)
	assert_bool(sync.tied or b.has_meta(FoePairSync.TIED) or a.has_meta(FoePairSync.TIED)).is_false()
	assert_object(b.attack.data).is_same(small)


## ㄱ의 이어치기가 먼저 떴으면 둘째를 얹지 않는다.
func test_no_combo_on_top_of_a_follow_up() -> void:
	_duo(0, 0.5)
	_begin()
	while a.attack.state == EnemyAttack.State.WINDUP:
		sync.tick(DT)
		a.attack.tick(DT, a.global_position, player)
	sync.tick(DT)
	a.attack.state = EnemyAttack.State.WINDUP
	sync.tick(DT)
	assert_int(sync.counts.chain).override_failure_message(str(sync.counts)).is_equal(1)
	assert_int(sync.counts.go).is_equal(0)


## 곧 끝날 쉼은 당겨 쓴다: 난이도의 한도까지만. 보통·어려움은 당긴 만큼 다음 쉼에 돌려주고, 지옥은 아니다.
func test_a_rest_about_to_end_is_pulled_in() -> void:
	for mode in 3:
		_duo(mode)
		b.attack._cooldown = 10.0
		_begin()
		var start: float = 0.9 + sync.data.gaps[mode] - TellShowData.get_default().windup_for(b.attack.data, b.attack.tell_level)
		b.attack._cooldown = sync.data.pull[mode] - 0.02
		var held := b.attack._cooldown  # 이 시험은 쉬는 적의 시계를 안 돌린다: 시작할 때 남은 쉼 그대로
		var at := _strikes(3.0)
		assert_int(sync.counts.go).override_failure_message("난이도 %d (%.2f초에 시작) %s" % [mode, start, sync.counts]).is_equal(1)
		assert_int(sync.counts.pulled).is_equal(1)
		assert_float(at[1] - at[0]).is_equal_approx(sync.data.gaps[mode], 0.06)
		var rest := b.attack._cooldown
		b.attack.state = EnemyAttack.State.READY
		sync.tick(DT)
		assert_float(b.attack._cooldown - rest).is_equal_approx(held if mode < 2 else 0.0, 0.001)
		_duo(mode)
		b.attack._cooldown = sync.data.pull[mode] + 0.05
		_begin()
		_strikes(3.0)
		assert_int(sync.counts.go).is_equal(0)
		assert_int(sync.counts.cool).is_equal(1)


## 제 공격이 막 끝났거나 막 깨어났으면 당기지 않는다: 때릴 틈 0.6초는 남는다.
func test_the_opening_is_never_pulled_away() -> void:
	_duo(2)
	b.attack._cooldown = 0.5
	b._stun_left = 1.0
	_begin()
	for i in 12:  # 0.2초
		sync.tick(DT)
		a.attack.tick(DT, a.global_position, player)
	b._stun_left = 0.0
	var free := 0.0
	while not sync.tied and sync.first != null:
		sync.tick(DT)
		free += DT
		if a.attack.state == EnemyAttack.State.WINDUP:
			a.attack.tick(DT, a.global_position, player)
	assert_bool(not sync.tied or free >= sync.data.opening - DT).override_failure_message("깨어난 뒤 %.2f초에 당김" % free).is_true()
	assert_int(sync.counts.go).is_equal(0)
	assert_int(sync.counts.gap).override_failure_message(str(sync.counts)).is_equal(1)
