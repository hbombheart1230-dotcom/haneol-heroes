extends GdUnitTestSuite
## 날아가는 동작 동안만 3D 칸이 넓다 (FlyCell, 12-29 왜군 총병 중장이 솟을 때 칸 위에서 잘림).

const Switch := preload("res://scripts/art/live3d/live3d_switch.gd")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const CAPTAIN := "res://data/enemies/waegun_gunner_captain.tres"

var _was: Variant
var _now := 100.0


func before_test() -> void:
	_was = ProjectSettings.get_setting(Switch.SETTING, true)
	ProjectSettings.set_setting(Switch.SETTING, true)
	EnemyAttack.clock = func() -> float: return _now


func after_test() -> void:
	EnemyAttack.clock = Callable()
	ProjectSettings.set_setting(Switch.SETTING, _was)


func test_cell_is_wide_only_while_flying() -> void:
	var e := _enemy()
	var rig: Node = EnemySprite3D.rig_of(e)
	var d: Live3DHeroData = rig.data
	var base: Vector2i = rig.viewport.size
	assert_float(d.fly_view).is_greater(d.room)
	FlyCell.tick(e, rig, "run")
	assert_object(rig.viewport.size).is_equal(base)
	FlyCell.tick(e, rig, "fly")
	assert_int(rig.viewport.size.x).is_equal(roundi(d.frame * d.render_scale * d.fly_view))
	assert_float(float(e.get_meta(EnemySprite.ROOM))).is_equal_approx(d.fly_view, 0.001)
	_now += FlyCell.LINGER * 0.5
	FlyCell.tick(e, rig, "idle")  # 섞여 내려오는 동안은 아직 넓게
	assert_int(rig.viewport.size.x).is_greater(base.x)
	_now += FlyCell.LINGER
	FlyCell.tick(e, rig, "idle")
	assert_object(rig.viewport.size).is_equal(base)
	assert_float(float(e.get_meta(EnemySprite.ROOM))).is_equal_approx(d.room, 0.001)


func test_leave_restores_a_flying_cell() -> void:
	var e := _enemy()
	var rig: Node = EnemySprite3D.rig_of(e)
	var base: Vector2i = rig.viewport.size
	FlyCell.tick(e, rig, "fly")
	FlyCell.leave(e, rig)
	assert_object(rig.viewport.size).is_equal(base)
	assert_bool(e.has_meta(FlyCell.UNTIL)).is_false()


func test_job_carries_the_width() -> void:
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/waegun_gunner.json"))
	var d := load("res://data/live3d/waegun_gunner_captain.tres") as Live3DHeroData
	assert_float(Live3DHeroData.from_job(job).fly_view).is_equal_approx(d.fly_view, 0.001)


func _enemy() -> Enemy:
	var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
	e.data = load(CAPTAIN)
	add_child(e)
	e.set_physics_process(false)
	return e
