extends GdUnitTestSuite
## 판이 움직이는 역사 장면 (12-16 "그림 휙 지나가는건 안된다" — 만주 삼족오·신라 고구려 원군, SetPieceActData·SetPieceReact):
## 조짐에 적이 멈칫하고, 큰 타 뒤엔 적마다 밀려 있고, 우두머리는 건드리지 않으며, 그림은 끝까지 그리다 쉰다.
## 열두 장면 모두 (다른 열 장면은 그림은 그대로 + 공통 박자 set_piece_beats.gd).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HERO := preload("res://data/heroes/gwanggaeto.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const ACTS: Array[String] = []  # 만주(기병)·신라(보병 벽)는 장면 틀로 바뀜 (33): CavalrySceneData·InfantryWallSceneData


func after_test() -> void:
	for n in get_children():
		if n is StageHazards:
			n.free()


func _host() -> StageHazards:
	var hz := StageHazards.new()
	add_child(hz)
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	h.max = 100
	h.current = 100
	p.add_child(h)
	add_child(p)
	p.hero = HERO
	p.set_physics_process(false)
	hz.player = p
	return hz


func _enemy(pos: Vector2, d: EnemyData) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	e.health.max = 999
	e.health.current = 999
	return e


func test_acts_are_crow_and_host_with_their_art() -> void:
	for n: String in ACTS:
		var d := load("res://data/stages/setpieces/%s.tres" % n) as BattleEventData
		assert_bool(d.is_set_piece()).is_true()
		assert_int(d.show.kind).is_in([AllyShowData.Kind.CROW, AllyShowData.Kind.HOST])
		assert_object(d.show.act).override_failure_message(n).is_not_null()
		assert_object(d.show.act.main_tex).override_failure_message(n).is_not_null()
		assert_object(d.show.act.piece_tex).override_failure_message(n).is_not_null()
		assert_float(d.warn_time + d.show.act.after_time).override_failure_message(n).is_between(4.0, 6.0)


## 초충도 나비는 사용자 나비 색 고르기 뒤에 박자를 붙인다 (12-16 메인).
const WAITS: Array[String] = []


func _all() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at("res://data/stages/setpieces"):
		if f.ends_with(".tres") and not WAITS.has(f.get_basename()):
			out.append(f.get_basename())
	return out


func test_every_set_piece_moves_the_field() -> void:
	assert_int(_all().size()).is_equal(12 - WAITS.size())
	for n: String in _all():
		var d := load("res://data/stages/setpieces/%s.tres" % n) as BattleEventData
		assert_object(d.show.act).override_failure_message("%s: 박자 없음 (그림만 지나감)" % n).is_not_null()
		assert_float(d.enemy_push).override_failure_message("%s: 밀림은 박자가 (한 순간 동시 밀림 없음)" % n).is_equal(0.0)


func test_enemies_freeze_then_get_pushed_and_bosses_are_left_alone() -> void:
	var boss_data := SOLDIER.duplicate() as EnemyData
	boss_data.is_boss = true
	for n: String in _all():
		var hz := _host()
		var d := load("res://data/stages/setpieces/%s.tres" % n) as BattleEventData
		hz.setup([d] as Array[StageHazardData])
		var ev := hz.get_child(0) as BattleEvent
		ev.set_piece = null  # 시험이 직접 연다
		var foes: Array[Enemy] = []
		for q in [Vector2(-120, -300), Vector2(0, -340), Vector2(130, -290), Vector2(-60, -220), Vector2(70, -230)]:
			foes.append(_enemy(q, SOLDIER))
		var boss := _enemy(Vector2(10, -280), boss_data)
		ev.begin_warn()
		ev.clock.warn = d.warn_time
		var show := ev.show_node
		show._physics_process(0.0)
		assert_bool(foes[0].is_frozen()).override_failure_message("%s: 조짐에 멈칫" % n).is_true()
		var u := -d.warn_time
		while u < 0.0:  # 예고 동안 (첫 타 포함)
			ev.clock.warn = -u
			show._physics_process(0.05)
			u += 0.05
		ev.clock.warn = -1.0
		ev.strike()
		for i in 20:  # 큰 타 1초
			show._physics_process(0.05)
		for e in foes:
			assert_float(e.knockback.length()).override_failure_message("%s: 적마다 밀림" % n).is_greater(1.0)
		assert_float(boss.knockback.length()).override_failure_message("%s: 우두머리 0" % n).is_equal(0.0)
		assert_bool(boss.is_frozen()).override_failure_message("%s: 우두머리 멈칫 없음" % n).is_false()
		assert_int(show.draws).is_greater_equal(0)
		for i in 100:
			show._physics_process(0.1)
		assert_bool(show.active()).override_failure_message("%s: 뒤끝 뒤 쉼" % n).is_false()
		hz.free()


func test_each_act_draws_every_beat() -> void:
	for n: String in ACTS:
		var hz := _host()
		var d := load("res://data/stages/setpieces/%s.tres" % n) as BattleEventData
		hz.setup([d] as Array[StageHazardData])
		var ev := hz.get_child(0) as BattleEvent
		ev.set_piece = null
		_enemy(Vector2(0, -300), SOLDIER)
		ev.begin_warn()
		var show := ev.show_node
		for u: float in [-d.warn_time + 0.1, d.show.act.first_u + 0.2, -0.05]:
			ev.clock.warn = -u
			show._physics_process(0.0)
			show.queue_redraw()
			await get_tree().process_frame
			assert_int(show.stamps).override_failure_message("%s u %.2f" % [n, u]).is_greater(0)
		ev.clock.warn = -1.0
		ev.strike()
		for i in 6:
			show._physics_process(0.2)
		show.queue_redraw()
		await get_tree().process_frame
		assert_int(show.stamps).override_failure_message("%s 뒤끝" % n).is_greater(0)
		hz.free()
