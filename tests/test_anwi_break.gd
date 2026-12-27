extends GdUnitTestSuite
## 명량 안위의 배 (33): 길이 화면을 가로지르고 양옆 끝까지 큰 타 전에 닿음, 졸병은 물이 닿는 때에, 장면이 끝까지 그려지고 쉰다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const EVENT := preload("res://data/stages/setpieces/myeongnyang_anwi.tres")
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


func test_water_reaches_every_corner_before_big_hit() -> void:
	var s := EVENT.sweep.strokes[0]
	assert_float(s.from_u).is_greater(-EVENT.warn_time)
	for p: Vector2 in [Vector2(0.02, 0.98), Vector2(0.02, 0.05), Vector2(0.98, 0.95), Vector2(0.98, 0.05), Vector2(0.5, 0.5)]:
		assert_float(s.land_u(p * VIEW, VIEW)).override_failure_message(str(p)).is_between(s.from_u, 0.0)
	# 배가 지나는 자리가 먼저, 양옆은 나중
	assert_float(s.land_u(s.at(0.5, VIEW), VIEW)).is_less(s.land_u(Vector2(0.02, 0.05) * VIEW, VIEW))


func test_soldiers_fall_when_water_arrives_and_scene_rests() -> void:
	var ev := _event()
	var view := ev.host.view_rect()
	var near := _soldier(view.position + view.size * Vector2(0.25, 0.72))
	var far := _soldier(view.position + view.size * Vector2(0.95, 0.1))
	ev.begin_warn()
	var show := ev.show_node
	var hit := EVENT.sweep.land_u(near.global_position - view.position, view.size)  # 시험 화면은 폰과 비율이 다르다
	for u: float in [hit - 0.06, hit + 0.06, -0.25]:
		ev.clock.warn = -u
		show._physics_process(0.0)
		ev.sweep.tick(u)
		await get_tree().process_frame
		assert_int(show.stamps).override_failure_message("u %.1f" % u).is_greater(3)
		assert_bool(near.health.is_alive()).override_failure_message("가까운 졸병 u %.1f" % u).is_equal(u < hit)
		assert_bool(far.health.is_alive()).override_failure_message("먼 졸병 u %.1f" % u).is_true()
	ev.clock.warn = -1.0
	ev.strike()
	assert_bool(far.health.is_alive()).is_false()
	assert_int(ev.sweep.felled).is_equal(2)
	for i in 30:
		show._physics_process(0.1)
	assert_bool(show.active()).is_false()
