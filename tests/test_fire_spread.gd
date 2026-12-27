extends GdUnitTestSuite
## 노량 번지는 불 (33): 불길 세 갈래가 화면을 덮고, 졸병은 불이 닿는 때에, 장면이 끝까지 그려지고 쉰다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const EVENT := preload("res://data/stages/setpieces/noryang_joint_fire.tres")
const VIEW := Vector2(660, 1174)


func after_test() -> void:
	for n in get_children():
		if n is StageHazards:
			n.free()


func _event() -> BattleEvent:
	var hz := StageHazards.new()
	add_child(hz)
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.hero = HERO
	p.set_physics_process(false)
	hz.player = p
	hz.setup([EVENT] as Array[StageHazardData])
	var ev := hz.get_child(0) as BattleEvent
	ev.set_piece = null
	return ev


func _soldier(at: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	return e


func test_fire_spreads_from_root_over_whole_screen() -> void:
	var d := EVENT.sweep
	var root := d.strokes[0].at(0.0, VIEW)
	for s in d.strokes:
		assert_vector(s.at(0.0, VIEW)).is_equal_approx(root, Vector2.ONE)  # 한 자리에서 갈라진다
		assert_float(s.from_u).is_greater(-EVENT.warn_time)
	var first := d.land_u(root, VIEW)
	for p: Vector2 in [Vector2(0.05, 0.2), Vector2(0.05, 0.75), Vector2(0.35, 0.95), Vector2(0.95, 0.95)]:
		assert_float(d.land_u(p * VIEW, VIEW)).override_failure_message(str(p)).is_between(first + 0.3, 0.0)


func test_flames_catch_when_fire_arrives_and_scene_rests() -> void:
	var ev := _event()
	var view := ev.host.view_rect()
	var near := _soldier(view.position + view.size * Vector2(0.62, 0.2))
	var far := _soldier(view.position + view.size * Vector2(0.03, 0.9))
	ev.begin_warn()
	var show := ev.show_node
	var painter: RefCounted = show._ships
	var lit := 0
	for u: float in [-1.0, -0.7, -0.4, -0.12]:
		ev.clock.warn = -u
		show._physics_process(0.0)
		ev.sweep.tick(u)
		assert_bool(far.health.is_alive()).is_true()
		await get_tree().process_frame
		var now: int = painter._low.list.size() + painter._high.list.size()
		assert_int(now).override_failure_message("불꽃 u %.2f" % u).is_greater_equal(lit)
		lit = now
	assert_int(lit).is_greater(30)
	assert_bool(near.health.is_alive()).is_false()
	ev.clock.warn = -1.0
	ev.strike()
	assert_bool(far.health.is_alive()).is_false()
	for i in 30:
		show._physics_process(0.1)
	assert_bool(show.active()).is_false()
	assert_int(painter._high.fires().size()).is_equal(0)
