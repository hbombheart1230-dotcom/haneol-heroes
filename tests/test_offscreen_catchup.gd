extends GdUnitTestSuite
## 화면 밖 따라붙기 (OffscreenCatchup, 사용자 12-10): 판정 화면 밖에 delay초 넘게 있으면 빨리 걷고(졸병 1.8 / 원거리·단단한 적 2.5),
## 화면에 들어오면 평소 속도. 원거리는 화면 밖에서 거리 유지 고리에 서지 않고, 화면 가장자리에서는 밖으로 물러나지 않는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const ARCHER := preload("res://data/enemies/archer.tres")
const MELEE := preload("res://data/enemies/chaser.tres")
const ELITE := preload("res://data/enemies/waegun_elite.tres")
const HERO := preload("res://data/heroes/yi_sun_sin.tres")

var player: Player
var cam: Camera2D
var t := 0.0


func before_test() -> void:
	OffscreenCatchup.reset()
	t = 0.0
	EnemyAttack.clock = func() -> float: return t
	cam = Camera2D.new()
	cam.position_smoothing_enabled = false
	add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	var caster := SkillCaster.new()
	caster.name = "SkillCaster"
	caster.player = player
	caster.kit = HERO.kit
	player.add_child(caster)
	add_child(player)
	player.global_position = Vector2.ZERO
	await get_tree().process_frame


func after_test() -> void:
	OffscreenCatchup.reset()
	EnemyAttack.clock = Callable()
	if is_instance_valid(cam):
		cam.queue_free()


func _rect() -> Rect2:
	return CameraView.rect(get_viewport())


func _enemy(data: EnemyData, pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = data
	e.target = player
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	return e


## 화면 위쪽 밖 (여유 넘어) 자리.
func _above(dx: float = 0.0) -> Vector2:
	return Vector2(_rect().get_center().x + dx, _rect().position.y - 200.0)


func test_data_values() -> void:
	var d := OffscreenCatchup.get_default()
	assert_bool(d.enabled).is_true()
	assert_float(d.delay).is_equal_approx(0.5, 0.001)
	assert_float(d.mult_normal).is_equal_approx(1.8, 0.001)
	assert_float(d.mult_ranged).is_equal_approx(2.5, 0.001)
	assert_float(d.mult_hard).is_equal_approx(2.5, 0.001)


func test_mult_after_delay_by_kind() -> void:
	var g := _enemy(MELEE, _above(-100))
	var a := _enemy(ARCHER, _above(0))
	var el := _enemy(ELITE, _above(100))
	var on := _enemy(MELEE, _rect().get_center() + Vector2(40, 40))
	for e: Enemy in [g, a, el, on]:
		assert_float(OffscreenCatchup.mult(e)).is_equal(1.0)  # 처음 본 순간은 평소
	t = 0.3
	assert_float(OffscreenCatchup.mult(g)).is_equal(1.0)  # 아직 delay 전
	t = 0.6
	assert_float(OffscreenCatchup.mult(g)).is_equal_approx(1.8, 0.001)
	assert_float(OffscreenCatchup.mult(a)).is_equal_approx(2.5, 0.001)
	assert_float(OffscreenCatchup.mult(el)).is_equal_approx(2.5, 0.001)
	assert_float(OffscreenCatchup.mult(on)).is_equal(1.0)  # 화면 안
	g.global_position = _rect().get_center()  # 들어오면 곧 평소, 시각 지움
	assert_float(OffscreenCatchup.mult(g)).is_equal(1.0)
	assert_bool(g.has_meta(OffscreenCatchup.SINCE)).is_false()


func test_exempt_and_hidden_stay_normal() -> void:
	var ex_data := MELEE.duplicate() as EnemyData
	ex_data.offscreen_exempt = true
	var fixed_data := MELEE.duplicate() as EnemyData
	fixed_data.move_speed = 0.0
	var ex := _enemy(ex_data, _above(-100))
	var fixed := _enemy(fixed_data, _above(0))
	var inv := _enemy(MELEE, _above(100))
	inv.phase_invuln = 5.0
	for e: Enemy in [ex, fixed, inv]:
		OffscreenCatchup.mult(e)
	t = 1.0
	for e: Enemy in [ex, fixed, inv]:
		assert_float(OffscreenCatchup.mult(e)).is_equal(1.0)


func test_disabled_is_plain() -> void:
	var g := _enemy(MELEE, _above())
	OffscreenCatchup.get_default().enabled = false
	OffscreenCatchup.mult(g)
	t = 1.0
	assert_float(OffscreenCatchup.mult(g)).is_equal(1.0)


func test_chase_faster_offscreen_not_teleport() -> void:
	var a := _enemy(ARCHER, _above())
	OffscreenCatchup.get_default().enabled = false
	var v0 := EnemySteer.chase(a, [])
	OffscreenCatchup.get_default().enabled = true
	EnemySteer.chase(a, [])
	t = 0.6
	var v1 := EnemySteer.chase(a, [])
	assert_float(v1.length()).is_equal_approx(v0.length() * 2.5, 0.5)
	assert_float(v1.normalized().dot((player.global_position - a.global_position).normalized())).is_greater(0.99)  # 영웅 쪽으로 걸음
	assert_float(v1.length()).is_less(a.move_speed * 2.5 + 0.5)  # 걸음 (한 틀 순간이동 아님)


func test_ranged_does_not_back_out_of_screen() -> void:
	var r := _rect()
	var a := _enemy(ARCHER, Vector2(r.end.x - 20.0, r.get_center().y))  # 화면 안 오른쪽 가장자리
	player.global_position = a.global_position - Vector2(80, 0)  # 너무 가까움 → 원래는 오른쪽(밖)으로 물러남
	var v := EnemySteer.chase(a, [])
	assert_float(v.x).is_less_equal(0.01)
