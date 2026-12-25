extends GdUnitTestSuite
## 방패와 활의 휘청임 (메인 12-26, FoePairLadder.stumbled): 어려움부터 둘째 겨눔 전의 휘청임은 한 번 넘기고 다시 외친 뒤 겨눈다.
## 둘째 겨눔부터는 깨진다. 보통은 첫 휘청임에 깨진다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0
const SHIELD := 1

var player: Player
var sp: EnemySpawner
var pairs: FoePairs
var _at := 100.0


func before_test() -> void:
	BossSim.reset_globals()
	FoeHunt.stop()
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
	pairs = FoePairs.attach(sp)
	pairs.set_physics_process(false)


func after_test() -> void:
	FoeHunt.stop()
	BossSim.reset_globals()


func _foe(id: String, at: Vector2, mode: int) -> Enemy:
	sp.difficulty_mode = mode
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at)
	e.set_physics_process(false)
	return e


func _set_up(mode: int) -> void:
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	pairs.herder = null
	pairs.waiter = null
	pairs.done = 0
	pairs.broken = 0
	pairs.delayed = 0
	pairs.dazed = []
	pairs._text_wave = -99
	pairs.only = SHIELD
	player.global_position = Vector2.ZERO
	pairs.pair(_foe("jurchen_elite", Vector2(140, -300), mode), _foe("jurchen_bow_captain", Vector2(-40, -380), mode))


func _step() -> void:
	_at += DT
	pairs.tick(DT)
	for c in sp.get_children():
		var e := c as Enemy
		if e == null:
			continue
		if e.has_meta(FoePairMoves.GOAL):
			e.global_position += FoePairMoves.walk(e) * DT
		e.attack.tick(DT, e.global_position, player)


func _until(step: FoePairs.Step) -> void:
	for i in 60 * 16:
		if pairs.step == step:
			return
		_step()
	assert_int(pairs.step).override_failure_message("차례 %s에 못 감 (지금 %s, 미룸 %d)" % [FoePairs.Step.keys()[step], FoePairs.Step.keys()[pairs.step], pairs.delayed]).is_equal(step)


## 방패가 secs초 휘청였다 풀린다 (시험에서는 적의 물리가 멈춰 있다).
func _reel(secs: float) -> void:
	pairs.herder._stun_left = secs
	for i in roundi(secs / DT):
		_step()
	pairs.herder._stun_left = 0.0


func test_the_first_stagger_is_passed_once_and_the_aim_comes_back() -> void:
	for mode: int in [1, 2]:
		_set_up(mode)
		_until(FoePairs.Step.AMBUSH)
		_step()
		var bow := pairs.waiter
		var shots := bow.attack.strikes
		pairs.herder._stun_left = 0.6
		_step()
		assert_int(bow.attack.state).override_failure_message("첫 겨눔은 끊긴다").is_equal(EnemyAttack.State.READY)
		_reel(0.6)
		assert_int(pairs.step).is_equal(FoePairs.Step.TURN)
		assert_int(bow.attack.strikes).override_failure_message("그 살은 안 날아간다").is_equal(shots)
		assert_int(pairs.broken + pairs.delayed).override_failure_message("깨진 것도 미뤄진 것도 아니다").is_equal(0)
		var wait := 0.0
		var lit := 0.0
		while pairs.step == FoePairs.Step.TURN and wait < 5.0:
			_step()
			wait += DT
			lit += DT if bow.has_meta(EnemySprite.TOLD) and pairs.herder.has_meta(EnemySprite.TOLD) else 0.0
		assert_float(lit).override_failure_message("다시 온다는 몸 둘레 빛").is_greater(0.5)
		assert_int(pairs.step).is_equal(FoePairs.Step.AMBUSH)
		assert_float(wait).override_failure_message("풀린 뒤 읽을 틈").is_greater_equal(0.5)
		assert_int(bow.attack.strikes).is_equal(shots)
		_until(FoePairs.Step.REST if mode == 1 else FoePairs.Step.THIRD)
		assert_int(pairs.broken + pairs.delayed).is_equal(0)
		_until(FoePairs.Step.REST)
		assert_bool(bow.has_meta(EnemySprite.TOLD) or pairs.herder.has_meta(EnemySprite.TOLD)).is_false()


## 돌아간 뒤 (다시 겨누기 전) 휘청여도 한 번 넘긴다. 그 다음 휘청임은 깨진다: 다시 겨누기 전이든 겨누는 중이든.
func test_the_next_stagger_breaks() -> void:
	for how in 3:
		_set_up(2)
		_until(FoePairs.Step.AMBUSH)
		if how == 0:
			_until(FoePairs.Step.TURN)
		_reel(0.3)
		assert_int(pairs.broken).override_failure_message("경우 %d: 첫 휘청임" % how).is_equal(0)
		_step()
		if how == 1:
			_until(FoePairs.Step.AMBUSH)
			_step()
		pairs.herder._stun_left = 0.5
		_step()
		assert_int(pairs.step).override_failure_message("경우 %d" % how).is_equal(FoePairs.Step.REST)
		assert_int(pairs.broken).is_equal(1)
		assert_int(pairs.delayed).is_equal(0)


func test_normal_breaks_at_the_first_stagger() -> void:
	_set_up(0)
	_until(FoePairs.Step.AMBUSH)
	pairs.herder._stun_left = 0.5
	_step()
	assert_int(pairs.step).is_equal(FoePairs.Step.REST)
	assert_int(pairs.broken).is_equal(1)


## 다시 겨누는 동안 정말 밀려나면 깨진다 (규칙만 본다 — 지금 정예는 밀림 0.15배라 실제 한 방은 여기에 못 미친다, 검토 12-26).
func test_a_real_push_breaks_the_second_aim() -> void:
	_set_up(2)
	_until(FoePairs.Step.AMBUSH)
	_until(FoePairs.Step.TURN)
	_until(FoePairs.Step.AMBUSH)
	_step()
	pairs.herder.knockback = Vector2(600.0, 0)  # 밀려나는 속도를 바로
	for i in 12:
		if pairs.step != FoePairs.Step.REST:
			_step()
	assert_int(pairs.step).is_equal(FoePairs.Step.REST)
	assert_int(pairs.broken).is_equal(1)


## 외침부터 끝까지 졸병 무리의 차례도 멈춘다 (GruntSquads.stand_by).
func test_grunt_turns_stand_by_through_the_combo() -> void:
	_set_up(2)
	GruntSquads.clear()
	EnemyAttack.clock = func() -> float: return _at  # 벽시계 대신 한 걸음씩: 한 틱이라도 빠지면 드러난다
	assert_bool(GruntSquads.standing(EnemyAttack.now_sec())).is_false()
	for step: FoePairs.Step in [FoePairs.Step.PLACE, FoePairs.Step.AMBUSH, FoePairs.Step.TURN, FoePairs.Step.THIRD]:
		_until(step)
		assert_bool(GruntSquads.standing(EnemyAttack.now_sec())).override_failure_message(str(step)).is_true()


## 영웅 등 뒤가 벽이면 앞뒤 가위를 고르지 않는다 (뒤로 돌 자리가 없어 외치고 미루기를 되풀이하던 것). 자리가 있으면 고른다.
func test_no_pincer_with_a_wall_behind_the_hero() -> void:
	_set_up(0)
	pairs.only = 0
	var was := sp.arena_rect
	sp.arena_rect = Rect2(-600, -600, 1200, 660)  # 아래 벽이 영웅 바로 뒤
	assert_object(FoePairMoves.pick(pairs)[0]).is_not_same(pairs.data.moves[0])
	sp.arena_rect = Rect2(-600, -600, 1200, 1200)
	pairs.pick_wave = -99
	assert_object(FoePairMoves.pick(pairs)[0]).is_same(pairs.data.moves[0])
	sp.arena_rect = was


## 앞뒤 가위가 자리를 못 잡으면: 꺼 두면 미루고, 켜면 (FoePairData.instead) 그 자리에서 쓸기로 이어 끝까지 간다. 보통과 지옥.
func test_pincer_without_room_goes_on_as_a_sweep() -> void:
	for mode: int in [0, 2]:
		for on: bool in [false, true]:
			_set_up(mode)
			pairs.only = 0
			pairs.data = pairs.data.duplicate()
			pairs.data.instead = on
			_until(FoePairs.Step.PLACE)
			pairs.herder.global_position = Vector2(40, -200)
			pairs.waiter.global_position = Vector2(-40, -260)  # 둘 다 앞: 앞뒤로 못 섰다
			pairs.left = 0.0
			pairs.tick(DT)
			var why := "난이도 %d 켬 %s" % [mode, on]
			assert_int(pairs.step).override_failure_message(why).is_equal(FoePairs.Step.HERD if on else FoePairs.Step.REST)
			assert_int(pairs.delayed).override_failure_message(why).is_equal(0 if on else 1)
			if on:
				_until(FoePairs.Step.REST)
				assert_int(pairs.done).override_failure_message(why).is_equal(1)
