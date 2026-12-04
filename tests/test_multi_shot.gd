extends GdUnitTestSuite
## 데이터로 정한 여러 발 (EnemyAttackData.shot_count·shot_spread, 우두머리 원거리 견제 build/plan/boss_ranged_12-03.md):
## SmartMoves.shot_dirs가 성질 부채(FAN_SHOT)보다 먼저 보고, 이어 쏘기 중이어도 늘 부채. 한 발(기본)은 예전과 같다.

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


func _gunner(count: int, spread: float, follow: EnemyAttackData = null) -> Enemy:
	var e: Enemy = sp.spawn_at(GUNNER, Vector2.ZERO)
	e.set_physics_process(false)
	var d := e.attack.data.duplicate() as EnemyAttackData
	d.shot_count = count
	d.shot_spread = spread
	d.follow_up = follow
	e.attack.data = d
	e.attack.aim_dir = Vector2.DOWN
	return e


func _angles(dirs: Array) -> Array:
	var out: Array = dirs.map(func(v: Vector2) -> float: return snappedf(rad_to_deg(Vector2.DOWN.angle_to(v)), 0.1))
	out.sort()
	return out


func test_data_fan_around_the_aim() -> void:
	assert_array(SmartMoves.shot_dirs(_gunner(1, 12.0).attack)).is_equal([Vector2.DOWN])  # 기본 한 발
	assert_array(_angles(SmartMoves.shot_dirs(_gunner(5, 10.0).attack))).is_equal([-20.0, -10.0, 0.0, 10.0, 20.0])
	var shot2 := EnemyAttackData.new()
	shot2.kind = EnemyAttackData.Kind.SHOOT
	assert_int(SmartMoves.shot_dirs(_gunner(3, 13.0, shot2).attack).size()).is_equal(3)  # 이어 쏘기 첫 발도 부채 (지옥 일제 사격 두 번)


func _arrows() -> Array:
	return sp.get_children().filter(func(c: Node) -> bool: return c is EnemyArrow)


func test_fire_spawns_one_arrow_per_dir() -> void:
	var e := _gunner(3, 15.0)
	EnemyActions.fire_arrow(e)
	var got := _arrows()
	assert_int(got.size()).is_equal(3)
	assert_array(_angles(got.map(func(a: EnemyArrow) -> Vector2: return a.direction))).is_equal([-15.0, 0.0, 15.0])
