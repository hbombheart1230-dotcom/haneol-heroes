extends GdUnitTestSuite
## 이어 노리기의 "이어서 셋 없음" (독립 검토 12-26에서 새던 길): 제 이어치기, 다른 적장의 붙잡힌 이어치기, 그 사이 친 적장 뒤의 다시 치기, 정예 털어내기. 그리고 막는 소품.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const INFERNO := "res://data/enemies/myeong_inferno.tres"
const SHADOW := "res://data/enemies/myeong_shadow.tres"
const CAPTAIN := "res://data/enemies/elite_warrior_captain.tres"
const DT := 1.0 / 60.0
const LAND := Vector2(-60, 160)

var player: Player
var sp: EnemySpawner
var reads: LandingRead


func before_test() -> void:
	BossSim.reset_globals()
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	reads = LandingRead.attach(sp)
	reads.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()


func _foe(path: String, at: Vector2) -> Enemy:
	var e := sp.spawn_at(load(path) as EnemyData, at)
	e.set_physics_process(false)
	e.difficulty_mode = 1
	return e


func _tick() -> void:
	reads.tick(DT)
	for c in sp.get_children():
		var e := c as Enemy
		if e and not e.health.is_dead():
			if not e.attack.is_chaining():
				e.attack._cooldown = maxf(e.attack._cooldown, 0.05)
			e.attack.tick(DT, e.global_position, player)


func _run(secs: float, stop: Callable = Callable()) -> void:
	for i in ceili(secs / DT):
		_tick()
		if stop.is_valid() and stop.call():
			return


## a가 d를 예고하고 영웅이 내닫기로 벗어난다. 예고는 곧 끝난다.
func _dodge(a: Enemy, d: EnemyAttackData) -> void:
	_tick()
	a.attack.data = d
	a.attack._cooldown = 0.0
	a.attack.hold_left = 0.0
	assert_bool(a.attack.begin_windup(a.global_position, player)).is_true()
	a.attack._timer = 0.05
	a.attack.late_hold = 0.0
	player._dash_start_pos = player.global_position
	player.global_position = LAND
	a.attack._evaded = true
	player.register_evade()


## 예고까지 간 뒤 secs초 동안 e가 다시 예고를 세웠나.
func _strikes_again(e: Enemy, secs: float) -> bool:
	var again := [false]
	_run(secs, func() -> bool:
		again[0] = again[0] or e.attack.state == EnemyAttack.State.WINDUP
		return again[0])
	return again[0]


func _to_tell() -> void:
	_run(2.0, func() -> bool: return reads.step == LandingRead.Step.TELL)
	assert_int(reads.step).is_equal(LandingRead.Step.TELL)


## 다시 치기가 아닌 제 이어치기 (정예의 한 걸음 더)도 이어 노리는 예고가 서면 쉰다.
func test_scripted_follow_up_rests_too() -> void:
	var a := _foe(CAPTAIN, Vector2(0, -90))
	_foe(SHADOW, Vector2(200, 60))
	var d := load(CAPTAIN).attack.duplicate() as EnemyAttackData
	d.recovery = 0.9  # 노려봄 (0.35초)보다 긴 빈틈: 예고가 설 때 아직 이어치기 전
	d.miss_recovery = 0.0
	d.follow_if_evaded = false
	assert_object(d.follow_up).is_not_null()
	_dodge(a, d)
	_to_tell()
	assert_int(a.attack.state).is_equal(EnemyAttack.State.RECOVER)
	assert_bool(_strikes_again(a, 5.0)).is_false()


## 붙잡혀 있던 다른 적장의 이어치기도 쉰다.
func test_held_chain_of_another_commander_rests() -> void:
	var a := _foe(INFERNO, Vector2(0, -150))
	_foe(SHADOW, Vector2(200, 60))
	var c := _foe(CAPTAIN, Vector2(-700, 160))
	_dodge(a, a.attack.patterns[0])
	_run(0.05)
	assert_int(reads.step).is_equal(LandingRead.Step.LOOK)
	c.attack.data = load(CAPTAIN).attack.follow_up
	c.attack._chained = true
	c.attack._cooldown = 0.0
	c.attack._since_strike = 5.0  # 피하기 전에 쳤다
	_to_tell()
	assert_bool(c.attack.is_chaining()).is_false()
	assert_bool(_strikes_again(c, 5.0)).is_false()


## 그 사이 다른 적장이 쳐서 접으면 주인의 다시 치기도 없다 (주인 · 다른 적장 · 또 주인 = 셋).
func test_no_second_strike_after_another_commander_struck() -> void:
	var a := _foe(INFERNO, Vector2(0, -150))
	_foe(SHADOW, Vector2(200, 60))
	var c := _foe(SHADOW, Vector2(-900, 160))
	_dodge(a, a.attack.patterns[0])
	assert_bool(a.attack.data.follow_if_evaded).is_true()
	_run(0.35, func() -> bool: return LandingReadAuthor.waits(a.attack))
	assert_bool(LandingReadAuthor.waits(a.attack)).is_true()
	c.attack.strikes += 1
	c.attack._since_strike = 0.0
	_tick()
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)
	assert_bool(_strikes_again(a, 3.0)).is_false()


## 처음 적장의 예고가 덜 끝난 채 다른 적장이 먼저 쳐도 같다. 한 번만 쉰다.
func test_no_second_strike_when_the_other_struck_first() -> void:
	var a := _foe(INFERNO, Vector2(0, -150))
	_foe(SHADOW, Vector2(200, 60))
	var c := _foe(SHADOW, Vector2(-900, 160))
	_dodge(a, a.attack.patterns[0])
	a.attack._timer = 0.4
	_run(0.05)
	c.attack.strikes += 1
	c.attack._since_strike = 0.0
	_tick()
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)
	assert_int(a.attack.state).is_equal(EnemyAttack.State.WINDUP)
	_run(1.0, func() -> bool: return a.attack.state == EnemyAttack.State.RECOVER)
	assert_int(a.attack.state).is_equal(EnemyAttack.State.RECOVER)
	assert_bool(_strikes_again(a, 3.0)).is_false()
	assert_bool(a.attack.has_meta(LandingReadAuthor.DONE)).is_false()


## 쉬기로 한 예고가 끊기면 표시도 사라진다: 다음에 피한 공격은 다시 친다.
func test_the_mark_ends_with_the_cancelled_tell() -> void:
	var a := _foe(INFERNO, Vector2(0, -150))
	_dodge(a, a.attack.patterns[0])
	LandingReadAuthor.release(a, true)
	assert_bool(a.attack.has_meta(LandingReadAuthor.DONE)).is_true()
	a.attack.cancel()
	reads.drop()
	reads.rest = 9.0
	player.global_position = Vector2.ZERO
	_dodge(a, a.attack.patterns[0])
	assert_bool(a.attack.has_meta(LandingReadAuthor.DONE)).is_false()
	_run(0.5, func() -> bool: return a.attack.state == EnemyAttack.State.RECOVER)
	assert_bool(_strikes_again(a, 3.0)).is_true()


## 협공이 시작해 접으면 주인의 다시 치기는 없다 (붙잡혀 있다가 협공 뒤에 불쑥 나오지 않게).
func test_a_pair_call_ends_the_authors_strike() -> void:
	var a := _foe(INFERNO, Vector2(0, -150))
	_foe(SHADOW, Vector2(200, 60))
	var pairs := FoePairs.attach(sp)
	pairs.set_physics_process(false)
	_dodge(a, a.attack.patterns[0])
	_run(0.35, func() -> bool: return LandingReadAuthor.waits(a.attack))
	assert_bool(LandingReadAuthor.waits(a.attack)).is_true()
	pairs.step = FoePairs.Step.CALL
	_tick()
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)
	assert_bool(a.attack.is_chaining()).is_false()
	assert_bool(_strikes_again(a, 3.0)).is_false()


## 이어 노리는 동안 다른 정예는 털어내지 않는다. 노리는 적장과 평소의 정예는 그대로.
func test_elites_do_not_shove_meanwhile() -> void:
	var a := _foe(INFERNO, Vector2(0, -150))
	var b := _foe(SHADOW, Vector2(200, 60))
	var c := _foe(CAPTAIN, LAND + Vector2(-60, 0))
	c.attack.hold(1.0)  # 노리는 적장으로 안 뽑히게
	assert_bool(LandingReadAuthor.quiet(c)).is_false()
	_dodge(a, a.attack.patterns[0])
	_to_tell()
	assert_object(reads.reader).is_same(b)
	assert_bool(LandingReadAuthor.quiet(c)).is_true()
	assert_bool(LandingReadAuthor.quiet(b)).is_false()
	assert_bool(Brace.allowed(c, player, CommanderKit.data().brace)).is_false()
	reads.drop()
	assert_bool(LandingReadAuthor.quiet(c)).is_false()


## 걸어 나가는 길은 막는 소품을 뚫고 지나가지 않는다.
func test_walk_out_goes_around_rocks() -> void:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.THRUST
	d.length = 400.0
	d.width = 80.0
	var k := EnemyAttack.new(d)
	LandingRead._nail(k, Vector2(-200, 0), Vector2.ZERO)
	var open := LandingRead.walk_out(k, Vector2.ZERO, sp)
	var o: Obstacles = auto_free(Obstacles.new())
	add_child(o)
	sp.pockets.obstacles = o
	o.build(PackedVector3Array([Vector3(0, 60, 40), Vector3(0, -60, 40)]))
	assert_float(LandingRead.walk_out(k, Vector2.ZERO, sp)).is_between(open + 1.0, LandingRead.FAR - 1.0)


## 쏘기만 하는 적장뿐이면 찾느라 기다리지 않는다.
func test_only_shooters_counts_as_alone() -> void:
	var a := _foe(INFERNO, Vector2(0, -150))
	var b := _foe(SHADOW, Vector2(200, 60))
	var shot := EnemyAttackData.new()
	shot.kind = EnemyAttackData.Kind.SHOOT
	var only: Array[EnemyAttackData] = [shot]
	b.attack.patterns = only
	_dodge(a, a.attack.patterns[0])
	_run(0.05)
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)
	assert_int(int(reads.counts["alone"])).is_equal(1)
