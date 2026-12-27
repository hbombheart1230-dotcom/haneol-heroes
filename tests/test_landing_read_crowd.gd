extends GdUnitTestSuite
## 이어 노리기 (LandingRead)와 졸병 교통정리 (GruntSquads: 줄에서 차례를 기다리느라 공격을 미룸)가 함께 돌 때 (메인 12-26):
## 줄은 졸병만 세우니 이어 노리기의 때는 그대로이고, 미뤄진 졸병이 풀려도 적장의 공격은 둘까지다. 교통정리가 없는 판에서도 돈다 (줄 셈만 거른다).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const INFERNO := "res://data/enemies/myeong_inferno.tres"
const SHADOW := "res://data/enemies/myeong_shadow.tres"
const GRUNT := "res://data/enemies/chaser.tres"
const LANES := "res://scripts/combat/grunt_squads.gd"
const DT := 1.0 / 60.0
const LAND := Vector2(-60, 160)

var player: Player
var sp: EnemySpawner
var reads: LandingRead
var foes: Array[Enemy] = []
var grunts: Array[Enemy] = []
var now := 0.0
var held := 0  # 줄에 서서 공격을 미룬 졸병 틱
var freed := 0  # 줄에 섰다가 풀려 예고를 시작한 졸병
var _waited := {}


func _stage(crowd: bool) -> void:
	BossSim.reset_globals()
	AttackTokens.clear()
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	held = 0
	freed = 0
	_waited = {}
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	h.max = 100000
	h.current = 100000
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	reads = LandingRead.attach(sp)
	reads.set_physics_process(false)
	foes = [_foe(INFERNO, Vector2(0, -150)), _foe(SHADOW, Vector2(200, 60)), _foe(SHADOW, Vector2(-250, 40))]
	grunts = []
	if crowd:
		for i in 12:  # 세 무리: 모두 칠 거리 안이라 줄만 아니면 곧장 친다
			grunts.append(_foe(GRUNT, LAND + Vector2(110, 0).rotated(TAU * i / 12.0)))


func after_test() -> void:
	EnemyAttack.clock = Callable()
	AttackTokens.clear()
	BossSim.reset_globals()


func _foe(path: String, at: Vector2) -> Enemy:
	var e := sp.spawn_at(load(path) as EnemyData, at)
	e.set_physics_process(false)
	e.difficulty_mode = 1
	return e


func _tick() -> void:
	now += DT
	reads.tick(DT)
	for e: Enemy in foes + grunts:
		var was := e.attack.state
		e.attack.tick(DT, e.global_position, player)
		EnemyMeleeContext.apply(e)
		if e in grunts:
			var to := player.global_position - e.global_position
			e.brain.steer(to.normalized(), to.length())
			if was == EnemyAttack.State.READY and e.attack.state == EnemyAttack.State.WINDUP and _waited.has(e):
				freed += 1
				_waited.erase(e)
			if e.brain.get("on_ring"):
				held += 1
				_waited[e] = true


## 첫 적장의 공격을 피하고, 이어 노리기가 끝날 때까지. 반환 = [예고가 선 초, 피한 뒤 적장들이 친 횟수].
func _play() -> Array:
	for i in 20:  # 줄이 서고 차례가 돌게
		for e in foes:
			e.attack._cooldown = 0.3
		_tick()
	var a := foes[0]
	a.attack.data = a.attack.patterns[0]
	a.attack._cooldown = 0.0
	a.attack.hold_left = 0.0
	assert_bool(a.attack.begin_windup(a.global_position, player)).is_true()
	player._dash_start_pos = player.global_position
	player.global_position = LAND
	a.attack._evaded = true
	player.register_evade()
	held = 0  # 피한 뒤의 줄만 센다
	freed = 0
	var before := _strikes()
	var from := now
	var tell_at := -1.0
	for i in 600:
		_tick()
		if reads.step == LandingRead.Step.TELL and tell_at < 0.0:
			tell_at = now - from
		if reads.step == LandingRead.Step.IDLE or (reads.step == LandingRead.Step.AFTER and reads.left <= 0.0):
			break
	return [tell_at, _strikes() - before]


func _strikes() -> int:
	var n := 0
	for e in foes:
		n += e.attack.strikes
	return n


func test_waiting_grunts_do_not_delay_the_read_or_make_a_third() -> void:
	_stage(false)
	var alone := _play()
	assert_float(alone[0]).override_failure_message("이어 노리기가 안 나왔다").is_greater(0.0)
	assert_int(alone[1]).is_equal(2)
	_stage(true)
	var crowd := _play()
	assert_float(crowd[0]).is_equal_approx(alone[0], DT * 1.5)
	assert_int(crowd[1]).is_equal(2)  # 피한 공격 + 이어 노린 공격
	if ResourceLoader.exists(LANES):
		assert_int(held).override_failure_message("줄에 선 졸병이 없어 아무것도 보지 못했다").is_greater(0)
		assert_int(freed).override_failure_message("미뤄졌다 풀린 졸병이 없다").is_greater(0)


## 줄은 적장을 세우지 않는다: 이어 노리는 적장도, 다시 치기를 기다리는 주인도.
func test_lanes_never_hold_a_commander() -> void:
	_stage(true)
	for i in 60:
		for e in foes:
			e.attack._cooldown = 0.3
		_tick()
		for e in foes:
			assert_bool(e.brain.get("on_ring") == true).is_false()
			if e.brain.has_method("squad_holds"):
				assert_bool(e.brain.call("squad_holds")).is_false()
