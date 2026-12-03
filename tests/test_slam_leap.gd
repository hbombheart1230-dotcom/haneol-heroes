extends GdUnitTestSuite
## 내려치기 뛰어들기 (사용자 2026-12-03 안 '가', EnemyAIData.slam_leap): 땅 내려치기 졸병은 예고 끝에 겨눈 원 가장자리로 뛰어들어
## 맞는 순간 몸이 원 가장자리에 온다. 숫자(피해·반지름·예고)는 그대로, 영웅을 밀지 않음, 정예·우두머리는 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := "res://data/enemies/jurchen_soldier.tres"  # 땅 내려치기 졸병 (왜군 졸병은 찌르기)
const MOUSE := "res://data/enemies/cc_mouse.tres"
const DT := 1.0 / 60.0

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	BossSim.reset_globals()
	var t := [0.0]
	EnemyAttack.clock = func() -> float: return t[0]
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
	BossSim.reset_globals()


func _grunt(path: String, at: Vector2) -> Enemy:
	var e := sp.spawn_at(load(path) as EnemyData, at)
	e.set_physics_process(false)
	e.global_position = at
	if e.has_meta(SpawnEntry.RISE_META):
		e.remove_meta(SpawnEntry.RISE_META)  # 솟아오르기 없이 바로 (시험)
	return e


## 예고가 끝날 때까지 손으로 굴린다. 반환: 친 순간 (적 자리, 겨눈 원 중심).
func _until_strike(e: Enemy) -> Array:
	var center := Vector2.INF
	for i in 240:
		var was := e.attack.state
		e._physics_process(DT)
		if e.attack.state == EnemyAttack.State.WINDUP:
			center = e.attack.target_point
		if was == EnemyAttack.State.WINDUP and e.attack.state != EnemyAttack.State.WINDUP:
			return [e.global_position, center]
	return [e.global_position, center]


## 170px 밖에서 시작해도 맞는 순간 몸이 원 가장자리 (반지름 + gap) 근처에 온다. 예고 원 자리·반지름은 그대로.
func test_lands_at_circle_edge() -> void:
	for path in [SOLDIER, MOUSE]:
		player.global_position = Vector2.ZERO
		var e := _grunt(path, Vector2(0, -165))
		var r := _until_strike(e)
		var ai := Enemy.AI
		assert_bool(e.attack.slam_leap).override_failure_message(path).is_true()
		assert_vector(r[1]).override_failure_message("%s 원 중심은 영웅 자리" % path).is_equal_approx(Vector2.ZERO, Vector2(1, 1))
		var d: float = (r[0] as Vector2).distance_to(r[1])
		assert_float(d).override_failure_message("%s 친 순간 원 중심까지 %.0f" % [path, d]) \
			.is_between(e.attack.data.radius + ai.slam_leap_gap - 12.0, e.attack.data.radius + ai.slam_leap_gap + 12.0)
		e.free()


## 영웅 쪽으로 다가와 있어도 영웅 지금 자리에서 slam_leap_keep 안으로는 안 들어간다 (밀지 않음).
func test_does_not_crowd_hero() -> void:
	player.global_position = Vector2.ZERO
	var e := _grunt(SOLDIER, Vector2(0, -165))
	for i in 180:  # 첫 쿨타임이 지나 예고를 시작할 때까지
		e._physics_process(DT)
		e.global_position = Vector2(0, -165)
		if e.attack.state == EnemyAttack.State.WINDUP:
			break
	assert_int(e.attack.state).is_equal(EnemyAttack.State.WINDUP)
	player.global_position = Vector2(0, -110)  # 영웅이 원 가장자리 쪽으로 걸어 나옴
	var r := _until_strike(e)
	assert_float((r[0] as Vector2).distance_to(player.global_position)).is_greater_equal(Enemy.AI.slam_leap_keep - 6.0)
	e.free()


## 정예·우두머리의 내려치기는 뛰어들지 않는다 (제 예고 규칙 그대로).
func test_elites_do_not_leap() -> void:
	player.global_position = Vector2.ZERO
	var e := _grunt("res://data/enemies/waegun_elite.tres", Vector2(0, -150))
	e._physics_process(DT)
	assert_bool(e.attack.slam_leap).is_false()
	e.free()
