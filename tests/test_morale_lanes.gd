extends GdUnitTestSuite
## 적 사기 (TroopFlinch·BeatBuff)와 졸병 줄 (GruntSquads)이 겹치는 자리. 규칙: 움찔한 졸병은 제 자리를 지키고, 움찔한 동안 차례는 칠 수 있는 무리가 먼저.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const ELITE := preload("res://data/enemies/waegun_captain.tres")

var player: Player
var sp: EnemySpawner
var now := 0.0
var d: TroopMoraleData
var sd: GruntSquadData


func before_test() -> void:
	BossSim.reset_globals()
	AttackTokens.clear()
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	d = TroopFlinch.data()
	sd = GruntSquadData.get_default()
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


func after_test() -> void:
	await get_tree().process_frame
	for c in sp.get_children():
		c.free()
	AttackTokens.clear()
	BossSim.reset_globals()


func _spawn(e_data: EnemyData, at: Vector2) -> Enemy:
	var e := sp.spawn_at(e_data, at)
	e.set_physics_process(false)
	return e


## 한 무리 (넷)를 from 둘레에 세우고 줄에 알린다.
func _squad(from: Vector2) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for i in 4:
		var e := _spawn(SOLDIER, from.rotated((i - 1.5) * 0.25))
		e.attack._cooldown = 0.0
		out.append(e)
		_sense(e)
	return out


func _sense(e: Enemy) -> void:
	e._melee_context()
	var to := player.global_position - e.global_position
	e.brain.steer(to.normalized(), to.length())


## 몸 낮춤·움찔은 맞은 것이 아니다: 줄의 졸병이 영웅에게 다가서지 않고, 들어온 무리의 차례도 넘어가지 않는다.
func test_a_shudder_is_not_a_hit() -> void:
	var s := _squad(Vector2(0, -260))
	assert_object(GruntSquads.squad_of(s[0].brain.id)).is_not_null()
	for e in s:
		e.reaction.jolt(Vector2.DOWN, d.crouch_deep)
		_sense(e)
		assert_float(e.brain.hit_age).is_greater(sd.hit_stay)
	GruntTurns.enter(GruntSquads.squad_of(s[0].brain.id), true, sd, now)
	assert_int(GruntTurns.left(GruntSquads.squad_of(s[0].brain.id), sd)).is_equal(4)
	s[0].reaction.on_hit(1, 10, Vector2.UP)  # 정말 맞은 것은 예전 그대로
	_sense(s[0])
	assert_float(s[0].brain.hit_age).is_less(sd.hit_stay)


## 움찔한 무리는 자리를 지키고, 안 움찔한 무리가 먼저 들어온다. 풀리면 다시 들어올 수 있다.
func test_flinched_group_keeps_its_place_but_the_ready_one_goes_first() -> void:
	var s := _squad(Vector2(0, -260))
	var o := _squad(Vector2(0, 260))
	var a := GruntSquads.squad_of(s[0].brain.id)
	var b := GruntSquads.squad_of(o[0].brain.id)
	assert_object(a).is_not_same(b)
	GruntTurns.enter(a, false, sd, now - 10.0)  # a가 더 오래 기다렸다
	GruntTurns.enter(b, false, sd, now - 5.0)
	for e in s:
		TroopFlinch.flinch(e, player.global_position, now, d)
		e.attack.hold(d.flinch_lock)
		_sense(e)
	for e in o:
		_sense(e)
	assert_object(GruntSquads.squad_of(s[0].brain.id)).is_same(a)
	assert_int(a.ids.size()).is_equal(4)
	assert_bool(GruntTurns._can_go(a, sd, now, true)).is_false()
	assert_bool(GruntTurns._can_go(b, sd, now, true)).is_true()
	GruntSquads._out_at = -INF
	GruntTurns.run(sd, now)
	assert_bool(b.inside and not a.inside).is_true()
	for e in s:
		e.attack.hold_left = 0.0
		_sense(e)
	assert_bool(GruntTurns._can_go(a, sd, now, true)).is_true()


## 기가 꺾여 조용한 틈에 안전장치가 다음 무리를 앞당기지 않는다.
func test_the_flinch_is_not_a_quiet_crowd() -> void:
	var s := _squad(Vector2(0, -260))
	assert_int(s.size()).is_equal(4)
	var el := _spawn(ELITE, Vector2(60, -260))
	GruntSquads.hush(now - 1.0)
	el.health.kill()
	assert_float(GruntSquads.quiet_for(now + d.flinch_lock)).is_less_equal(0.01)
