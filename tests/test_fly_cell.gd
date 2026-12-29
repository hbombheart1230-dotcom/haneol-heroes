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


## 칸은 솟는 몸을 담을 만큼 (tools/live3d/room_probe.gd로 잰 fly 값 + 테두리 여유, 지나치게 넓지 않게) · 굽기 자료와 같은 값.
func test_width_holds_the_leap_and_matches_the_job() -> void:
	for row: Array in [["waegun_gunner_captain", "waegun_gunner", 1.75], ["jurchen_bow_captain", "jurchen_archer", 1.55],
			["gu_jurchen_bow_chief", "jurchen_archer", 1.55], ["khitan_bow_captain", "biryeo_archer", 1.58],
			["jurchen_horn", "jurchen_soldier", 1.65], ["khitan_shaman", "biryeo_soldier", 1.72],
			["cc2_hopper_leader", "cc_grasshopper", 1.65], ["cc_hopper_captain", "cc_grasshopper", 1.65], ["cc_beetle_drummer", "cc_beetle", 1.62]]:
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % row[1]))
		var d := load("res://data/live3d/%s.tres" % row[0]) as Live3DHeroData
		assert_float(d.fly_view).override_failure_message(row[0]).is_between(float(row[2]) + 0.05, float(row[2]) + 0.2)
		assert_float(Live3DHeroData.from_job(job).fly_view).override_failure_message(row[1]).is_equal_approx(d.fly_view, 0.001)


func _enemy() -> Enemy:
	var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
	e.data = load(CAPTAIN)
	add_child(e)
	e.set_physics_process(false)
	return e
