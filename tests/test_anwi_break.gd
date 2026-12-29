extends GdUnitTestSuite
## 명량 안위의 배 (33): 길이 화면을 가로지르고 양옆 끝까지 큰 타 전에 닿음, 졸병은 포탄이 닿는 때에, 장면이 끝까지 그려지고 쉰다.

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


func test_shots_reach_every_corner_before_big_hit() -> void:
	var s := EVENT.sweep.strokes[0]
	assert_float(s.from_u).is_greater(-EVENT.warn_time)
	for p: Vector2 in [Vector2(0.02, 0.98), Vector2(0.02, 0.05), Vector2(0.98, 0.95), Vector2(0.98, 0.05), Vector2(0.5, 0.5)]:
		assert_float(s.land_u(p * VIEW, VIEW)).override_failure_message(str(p)).is_between(s.from_u, 0.0)
	# 배가 지나는 자리가 먼저, 양옆은 나중
	assert_float(s.land_u(s.at(0.5, VIEW), VIEW)).is_less(s.land_u(Vector2(0.02, 0.05) * VIEW, VIEW))


func test_soldiers_fall_when_shots_arrive_and_scene_rests() -> void:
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
		assert_bool(near.health.is_alive()).override_failure_message("가까운 졸병 u %.1f" % u).is_equal(u < hit)
		assert_bool(far.health.is_alive()).override_failure_message("먼 졸병 u %.1f" % u).is_true()
		await get_tree().process_frame
		assert_int(show.stamps).override_failure_message("u %.1f" % u).is_greater(3)
	ev.clock.warn = -1.0
	ev.strike()
	assert_bool(far.health.is_alive()).is_false()
	assert_int(ev.sweep.felled).is_equal(2)
	for i in 30:
		show._physics_process(0.1)
	assert_bool(show.active()).is_false()


## 사용자 12-28: 명량 뱃머리만 가장자리에서 크게. 배 뒤는 늘 화면 밖, 가운데는 비고, 오른쪽 아래 단추 위에 서고, 쏘기 전에 멈춰 있다. 물은 없다.
func test_bows_only_push_in_from_the_edge() -> void:
	var d := EVENT.show.scene as AnwiBreakData
	var b := d.bows
	assert_that(b.side).is_equal(PackedInt32Array([-1]))
	assert_bool(EVENT.sweep.fell_plain).is_true()
	for view: Vector2 in [VIEW, Vector2(660, 733)]:
		for i in b.count():
			var size := AllyBows.size_of(b, i, view)
			assert_float(size.y / view.y).is_between(0.25, 0.35)
			assert_float(b.at[i].y + size.y / view.y * 0.5).is_less(0.38)
			for f in int((EVENT.warn_time + b.leave.y) * 60.0):
				var u := f / 60.0 - EVENT.warn_time
				var tip := AllyBows.tip_at(b, i, u, EVENT.warn_time, view)
				assert_float(tip.x * b.side[i] + size.x * b.solid).override_failure_message("배 %d u %.2f: 배 뒤가 화면 안" % [i, u]).is_greater_equal(view.x * 0.5)
				assert_float(tip.x * b.side[i]).override_failure_message("배 %d u %.2f: 가운데를 덮음" % [i, u]).is_greater(0.0)
	var ev := _event()
	ev.begin_warn()
	var bows := ev.show_node._ships.bows as AllyBows
	assert_int(bows.shots.size()).is_greater(5)
	for s: Array in bows.shots:
		assert_float(s[2]).is_greater_equal(b.late[s[0]] + b.push_time - EVENT.warn_time - 0.001)


## 화면을 고루 덮는 닿는 자리마다, 판정의 획이 지나는 바로 그 때에 터진다. 큰 타 뒤에 터지는 것은 없다.
func test_every_hit_lands_with_the_sweep() -> void:
	var ev := _event()
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	var view := ev.host.view_rect()
	assert_int(painter.bows.bursts.size()).is_greater(16)
	var parts := {}
	for b: Array in painter.bows.bursts:
		var p: Vector2 = b[0] - view.position
		assert_float(b[1]).is_equal_approx(ev.sweep.d.land_u(p, view.size), 0.001)
		assert_float(b[1]).is_less_equal(0.0)
		parts[Vector2i(p / view.size * 2.0)] = true
	assert_int(parts.size()).is_equal(4)
	# 세로 폰·접는 폰 모두: 여섯 번의 포가 저마다 포탄을 쏘고, 배 아래 구석에도 닿는 자리가 있다
	for size: Vector2 in [VIEW, Vector2(660, 733)]:
		var guns := {}
		var under := 0
		for h: Array in painter.plan(size):
			if h[3] >= 0:
				guns[h[3]] = true
				assert_float(h[1] - painter.d.salvos[h[3]]).is_between(painter.d.flight.x - 0.001, painter.d.flight.y + 0.001)
			under += 1 if h[0].x < size.x * 0.4 and h[0].y > size.y * 0.8 else 0
		assert_int(guns.size()).override_failure_message("%s: 쏜 포 %s" % [size, guns.keys()]).is_equal(painter.d.salvos.size())
		assert_int(under).override_failure_message(str(size)).is_greater(0)


## 영웅이 달려 화면이 움직여도 닿는 자리는 지금 화면의 판정과 맞는다. 포탄이 떠난 뒤에는 땅에 박힌다.
func test_hits_follow_the_screen_until_they_fly() -> void:
	var ev := _event()
	ev.begin_warn()
	var show := ev.show_node
	var painter: RefCounted = show._ships
	var bows := painter.bows as AllyBows
	var was: Array = bows.bursts.map(func(b: Array) -> Vector2: return b[0])
	var moved := Vector2(150, 0)
	ev.host.player.global_position += moved
	var shift: Vector2 = painter.view().position + painter._hits[0][0] - was[0]
	ev.clock.warn = 0.7
	show._physics_process(0.0)
	painter._place()
	assert_float(shift.x).is_greater(100.0)
	for n in was.size():
		var h: Array = painter._hits[n]
		var left: float = h[1] if h[3] < 0 else painter.d.salvos[h[3]]
		assert_vector(bows.bursts[n][0]).is_equal_approx(was[n] + (Vector2.ZERO if left < -0.7 else shift), Vector2.ONE * 0.1)
