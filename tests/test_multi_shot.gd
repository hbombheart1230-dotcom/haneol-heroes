extends GdUnitTestSuite
## 여러 발 쏘기 (EnemyAttackData.shot_count·shot_spread, 우두머리 원거리 견제 build/plan/boss_ranged_12-03.md 공통 코드):
## 부채꼴로 shot_count발, 가운데가 겨눈 쪽. 한 발(기본)은 예전과 같다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const GUNNER := preload("res://data/enemies/waegun_gunner.tres")

var player: Player
var sp: EnemySpawner


func before_test() -> void:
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
	EnemyAttack.active_windups = 0


func test_dirs_fan_around_the_aim() -> void:
	var d := EnemyAttackData.new()
	assert_array(d.shot_dirs(Vector2.RIGHT)).is_equal([Vector2.RIGHT])  # 기본 한 발 = 예전 그대로
	d.shot_count = 5
	d.shot_spread = 10.0
	var dirs := d.shot_dirs(Vector2.RIGHT)
	assert_int(dirs.size()).is_equal(5)
	assert_vector(dirs[2]).is_equal_approx(Vector2.RIGHT, Vector2(0.001, 0.001))  # 가운데가 겨눈 쪽
	assert_float(rad_to_deg(dirs[0].angle_to(dirs[4]))).is_equal_approx(40.0, 0.01)
	assert_float(rad_to_deg(dirs[0].angle())).is_equal_approx(-rad_to_deg(dirs[4].angle()), 0.01)  # 좌우 같게
	d.shot_count = 4
	var even := d.shot_dirs(Vector2.UP)
	assert_float(rad_to_deg(even[1].angle_to(Vector2.UP))).is_equal_approx(5.0, 0.01)  # 짝수면 가운데 빈 줄을 사이에


func _arrows() -> Array:
	return sp.get_children().filter(func(c: Node) -> bool: return c is EnemyArrow)


func test_fire_spawns_one_arrow_per_dir() -> void:
	var e: Enemy = sp.spawn_at(GUNNER, Vector2.ZERO)
	e.set_physics_process(false)
	var d := e.attack.data.duplicate() as EnemyAttackData
	e.attack.data = d
	e.attack.aim_dir = Vector2.DOWN
	EnemyActions.fire_arrow(e)
	assert_int(_arrows().size()).is_equal(1)
	for a in _arrows():
		a.free()
	d.shot_count = 3
	d.shot_spread = 15.0
	EnemyActions.fire_arrow(e)
	var got := _arrows()
	assert_int(got.size()).is_equal(3)
	var angles: Array = got.map(func(a: EnemyArrow) -> float: return snappedf(rad_to_deg(Vector2.DOWN.angle_to(a.direction)), 0.1))
	angles.sort()
	assert_array(angles).is_equal([-15.0, 0.0, 15.0])
