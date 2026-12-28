extends GdUnitTestSuite
## 대마도 솟는 목책 (33 → 37): 토막이 졸병 발밑에서 쓰러지는 그 때에 솟아 옆으로 이어지고, 틈의 군사는 튕긴 졸병이 떨어지는 때에 친다. 영웅 곁은 비운다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const EVENT := preload("res://data/stages/setpieces/tsushima_gihae.tres")
const VIEW := Vector2(660, 1174)
const VIEWS: Array[Vector2] = [Vector2(660, 1468), Vector2(1057, 1170)]  # S20 · 폴드 안쪽
const Plan := preload("res://scripts/world/hazards/palisade_plan.gd")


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


## 솟는 목책에 걸린 졸병은 위로 튕겼다 제 높이로 떨어진다.
func test_felled_soldier_is_tossed_up_and_lands() -> void:
	var ev := _event()
	ev.set_physics_process(false)
	var view := ev.host.view_rect()
	var e := _soldier(view.position + view.size * Vector2(0.5, 0.88))
	var y := e.global_position.y
	var z := e.z_index
	ev.begin_warn()
	ev.sweep.tick(-0.7)
	assert_bool(e.health.is_alive()).is_false()
	var top := 0.0
	for i in 40:
		if i == 20:
			assert_int(e.z_index).is_equal(ev.show_node.z_index + 1)  # 뜬 몸은 말뚝 앞에
		ev.sweep.fly(0.0125)
		top = maxf(top, y - e.global_position.y)
	assert_float(top).is_greater(EVENT.sweep.fell_toss.x * 0.9)
	assert_int(e.z_index).is_equal(z)
	assert_float(e.global_position.y).is_equal_approx(y, 0.5)


## 그림이 비켜 가는 몸: 영웅·중장·정예와 우두머리 (졸병은 아님).
func test_leads_hold_the_boss_too() -> void:
	var ev := _event()
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	var soldier := _soldier(Vector2(40, 40))
	var boss: Enemy = ENEMY_SCENE.instantiate()
	boss.data = load("res://data/enemies/waegun_commander.tres")
	add_child(auto_free(boss))
	boss.set_physics_process(false)
	boss.global_position = Vector2(-120, -200)
	var at: Array[Rect2] = painter.leads()
	assert_bool(at.has(SetPieceReds.body(boss.global_position, 0.0))).is_true()
	assert_bool(at.has(SetPieceReds.body(soldier.global_position, 0.0))).is_false()


## 거인(구루시마·소다)은 제 그림 크기만큼 비킨다: 머리 높이와 어깨 옆에 박힌 말뚝도 몸 아래로.
func test_giants_are_cleared_by_their_drawn_size() -> void:
	var chief := load("res://data/enemies/tsushima_pirate_chief.tres") as EnemyData
	var small: Array[Rect2] = [SetPieceReds.body(Vector2.ZERO, 0.0)]
	var giant: Array[Rect2] = [SetPieceReds.body(Vector2.ZERO, chief.look_size)]
	for at: Vector2 in [Vector2(0, -500), Vector2(260, -100)]:
		assert_bool(SetPieceReds.near_lead(at, small, 120.0)).is_false()
		assert_bool(SetPieceReds.near_lead(at, giant, 120.0)).is_true()
	assert_bool(SetPieceReds.near_lead(Vector2(500, -100), giant, 120.0)).is_false()


## 장면이 도중에 치워져도 떠 있던 몸은 제 층·제 높이로. 필살 예고 동안은 뜬 몸도 예고를 덮지 않는다.
func test_tossed_soldier_is_put_down_when_the_scene_goes() -> void:
	var ev := _event()
	ev.set_physics_process(false)
	var view := ev.host.view_rect()
	var e := _soldier(view.position + view.size * Vector2(0.5, 0.88))
	var y := e.global_position.y
	var z := e.z_index
	ev.begin_warn()
	ev.sweep.tick(-0.7)
	ev.sweep.fly(0.2)
	assert_float(y - e.global_position.y).is_greater(100.0)
	assert_int(e.z_index).is_greater(z)
	ev.show_node._ships.reds.big = true
	ev.sweep.fly(0.01)
	assert_int(e.z_index).is_equal(z)
	ev.show_node._ships.reds.big = false
	ev.sweep.fly(0.01)
	ev.host.remove_child(ev)
	assert_int(e.z_index).is_equal(z)
	assert_float(e.global_position.y).is_equal_approx(y, 0.5)
	ev.free()


func test_soldiers_fall_row_by_row_and_scene_rests() -> void:
	var ev := _event()
	var view := ev.host.view_rect()
	var low := _soldier(view.position + view.size * Vector2(0.5, 0.88))
	var high := _soldier(view.position + view.size * Vector2(0.5, 0.05))
	ev.begin_warn()
	var show := ev.show_node
	var hit := EVENT.sweep.land_u(low.global_position - view.position, view.size)
	for u: float in [hit - 0.06, hit + 0.06, -0.5]:
		ev.clock.warn = -u
		show._physics_process(0.0)
		ev.sweep.tick(u)
		assert_bool(low.health.is_alive()).override_failure_message("아랫줄 u %.2f" % u).is_equal(u < hit)
		assert_bool(high.health.is_alive()).is_true()
		await get_tree().process_frame
	assert_int(show.stamps).is_greater(5)
	ev.clock.warn = -1.0
	ev.strike()
	assert_bool(high.health.is_alive()).is_false()
	for i in 30:
		show._physics_process(0.1)
	assert_bool(show.active()).is_false()


func _d() -> PalisadeLineData:
	return EVENT.show.scene as PalisadeLineData


## 화면 안에 고르게 흩어진 졸병 n명.
func _foes(n: int, size: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in n:
		out.append(Vector2(fposmod(i * 0.618 + 0.13, 1.0) * 0.9 + 0.05, fposmod(i * 0.381 + 0.07, 1.0) * 0.84 + 0.1) * size)
	return out


func _out(at: Vector2) -> float:
	return 1.0 if at.x > 300.0 else -1.0


func test_damage_and_times_stay() -> void:
	assert_int(EVENT.enemy_damage).is_equal(70)
	assert_int(EVENT.hero_damage).is_equal(0)
	assert_float(EVENT.warn_time).is_equal(1.5)
	assert_float(EVENT.commander_scale).is_equal(0.5)
	var s := EVENT.sweep.strokes
	assert_array([s[0].from_u, s[0].to_u, s[1].from_u, s[1].to_u, s[2].from_u, s[2].to_u]).is_equal([-1.15, -0.9, -0.68, -0.48, -0.25, -0.06])
	assert_int(_d().warm_textures().size()).is_equal(5)


## 졸병마다 발밑 토막이 그 졸병이 쓰러지는 때에 솟고, 옆 토막은 그 뒤에 번진다. 줄은 끊기지 않는다 (군사가 선 틈과 영웅 곁만).
func test_wood_rises_under_each_grunt_when_it_falls() -> void:
	var d := _d()
	for size in VIEWS:
		for n: int in [0, 1, 6, 15, 31]:
			var foes := _foes(n, size)
			var wall := Plan.pieces(d, EVENT.sweep, foes, size, Vector2(-999, -999), _out)
			assert_int(wall.size()).is_between(ceili(size.x / d.step) * 3, d.most)
			for p: PalisadePlan.Piece in wall:
				assert_float(p.up_u).is_between(-1.2, 0.0)
				assert_float(p.sink_u).is_greater(0.5)
				assert_float(p.sink_u + d.sink_time).is_less_equal(d.after_time() + 0.001)
				if p.foe >= 0:
					assert_float(p.up_u).is_equal_approx(EVENT.sweep.land_u(foes[p.foe], size), 0.001)
					assert_float(absf(p.at.x - foes[p.foe].x)).is_less(d.wood.size.x * 0.5)
			for i in foes.size():
				assert_bool(wall.any(func(p: PalisadePlan.Piece) -> bool: return absf(p.at.x - foes[i].x) < d.wood.size.x and absf(p.at.y - foes[i].y) < 86.0)).override_failure_message("졸병 %d/%d 밑에 토막이 없다" % [i, n]).is_true()


func test_out_of_ground_and_neighbours_differ() -> void:
	var d := _d()
	var wall := Plan.pieces(d, EVENT.sweep, [] as Array[Vector2], VIEWS[1], Vector2(-999, -999), _out)
	for i in wall.size() - 1:
		if wall[i].row == wall[i + 1].row:
			assert_int(wall[i].cell).is_not_equal(wall[i + 1].cell)
			assert_float(wall[i].up_u).is_not_equal(wall[i + 1].up_u)
	var p := wall[0]
	assert_float(Plan.out_of_ground(d, p, p.up_u - 0.01)).is_equal(0.0)
	assert_float(Plan.out_of_ground(d, p, p.up_u + d.rise)).is_greater(1.05)
	assert_float(Plan.out_of_ground(d, p, 0.4)).is_equal_approx(1.0, 0.001)
	assert_float(Plan.out_of_ground(d, p, d.after_time())).is_equal(0.0)


## 말뚝은 저마다 어긋나 솟되 첫 말뚝은 제때고, 스러지면 하나도 안 남는다. 같은 그림은 나란히 서지 않는다.
func test_stakes_rise_one_by_one_and_neighbours_look_different() -> void:
	var d := _d()
	assert_int(d.cuts.size()).is_equal(d.wood.frames)
	for cell in d.cuts.size():
		var p := Plan.Piece.new()
		p.cell = cell
		p.id = cell
		p.up_u = -0.5
		p.sink_u = 0.7
		var waits := {}
		for k in d.cuts[cell].size() + 1:
			var late := Plan.wait(d, p, k)
			waits[snappedf(late, 0.001)] = true
			assert_float(Plan.out_of_ground(d, p, -0.501 + late, late)).is_equal(0.0)
			assert_float(Plan.out_of_ground(d, p, -0.5 + late + d.rise, late)).is_greater(1.0)
			assert_float(Plan.out_of_ground(d, p, d.after_time(), late)).is_equal(0.0)
			if k > 0:
				assert_bool(k == 1 or d.cuts[cell][k - 1].x > d.cuts[cell][k - 2].x and d.cuts[cell][k - 1].y > d.cuts[cell][k - 2].y).is_true()
		assert_bool(waits.has(0.0)).is_true()
		assert_int(waits.size()).is_equal(d.cuts[cell].size() + 1)
	var size := Vector2(720, 1280)
	for n in [6, 14, 30]:
		var foes := _foes(n, size)
		var wall := Plan.pieces(d, EVENT.sweep, foes, size, size * 0.5, func(_at: Vector2) -> float: return 1.0)
		wall = Plan.open_gaps(d, wall, Plan.men(d, EVENT.sweep, foes, size, size * 0.5, 1.5, wall))
		for a in wall:
			for b in wall:
				if a != b and not a.held and not b.held:
					assert_bool(a.cell == b.cell and absf(a.at.x - b.at.x) < d.step * 1.1 and absf(a.at.y - b.at.y) < 40.0).override_failure_message("같은 토막 %s %s" % [a.at, b.at]).is_false()


## 군사 네다섯: 맡은 졸병이 튕겨 떨어지는 때에 치고, 서로 안 겹치고, 영웅 곁에 서지 않는다. 적이 없으면 목책 뒤에서 받친다.
func test_men_strike_the_falling_grunts_one_by_one() -> void:
	var d := _d()
	assert_float(d.late).is_between(EVENT.sweep.fell_toss.y * 0.8, EVENT.sweep.fell_toss.y)
	for size in VIEWS:
		var hero := size * 0.5
		for n: int in [0, 1, 6, 15, 31]:
			var foes := _foes(n, size)
			var wall := Plan.pieces(d, EVENT.sweep, foes, size, hero, _out)
			var men := Plan.men(d, EVENT.sweep, foes, size, hero, EVENT.warn_time, wall)
			assert_int(men.size()).override_failure_message("졸병 %d: 군사 %d" % [n, men.size()]).is_between(4, 5)
			var hits := {}
			for o: Array in men:
				var m: AmbushPlan.Man = o[0]
				assert_bool(m.target).is_equal(o[1] >= 0)
				assert_bool(Plan.near(d, m.hit, hero) and m.target).is_false()
				assert_float(m.go_u).is_greater(-EVENT.warn_time)
				if o[1] >= 0:
					assert_float(m.hit_u).is_equal_approx(EVENT.sweep.land_u(foes[o[1]], size) + d.late, 0.001)
					assert_float((foes[o[1]].x - m.hit.x) * m.side).is_greater(50.0)
					assert_bool(hits.has(snappedf(m.hit_u, 0.01))).is_false()
					hits[snappedf(m.hit_u, 0.01)] = true
				for q: Array in men:
					if q[0] != m:
						assert_float(((q[0].hit - m.hit) / Vector2(110, 80)).length()).is_greater(1.0)
			if n >= 15:
				assert_int(hits.size()).is_equal(d.blades)
			for p: PalisadePlan.Piece in Plan.open_gaps(d, wall, men):
				assert_bool(Plan.near(d, p.at, hero)).is_false()


## 판에서: 맡은 졸병이 쓰러진 뒤 떨어지는 때에 칼이 닿는다. 영웅이 먼저 쓰러뜨린 졸병에는 헛칼질하지 않는다. 모두 몸 아래 층.
func test_blades_meet_the_falling_bodies_in_play() -> void:
	var ev := _event()
	ev.set_physics_process(false)
	var v := ev.host.view_rect()
	var foes: Array[Enemy] = []
	for p: Vector2 in [Vector2(0.2, 0.85), Vector2(0.8, 0.62), Vector2(0.3, 0.6), Vector2(0.75, 0.32), Vector2(0.2, 0.3)]:
		foes.append(_soldier(v.position + v.size * p))
	ev.begin_warn()
	var show := ev.show_node
	var painter: RefCounted = show._ships
	var guard: RefCounted = painter.guard
	var lost: int = guard._backs.find(0) + 1
	var gone: Enemy = guard._bodies_of[lost]
	var fell := {}
	for k in range(-88, 60):
		var u := k / 60.0
		if k == -80:
			gone.health.kill()
		show.u = u
		if k <= 0:
			ev.sweep.tick(u)
		ev.sweep.fly(1.0 / 60.0)
		painter.paint(AllyShow.Part.HULL)
		for i in guard._men.size():
			var e: Variant = guard._bodies_of[i]
			if is_instance_valid(e) and e is Enemy and not e.health.is_alive() and not fell.has(i):
				fell[i] = u
	var struck := 0
	for i in guard._men.size():
		var m: AmbushPlan.Man = guard._men[i]
		if m.target:
			struck += 1
			assert_float(m.hit_u - fell[i]).is_between(0.3, 0.55)
		elif guard._bodies_of[i] != null and guard._backs[i] == 0:
			assert_bool(i == lost).override_failure_message("군사 %d: 까닭 없이 칼을 거둠" % i).is_true()
	assert_bool(guard._men[lost].target).is_false()
	assert_int(struck).is_equal(guard._backs.count(0) - 1)
	show.stamps = 0
	painter.paint(AllyShow.Part.FIRE)
	assert_int(show.stamps).is_equal(0)


## 우두머리가 있으면 목책이 그쪽으로 기운다.
func test_fence_leans_to_the_boss() -> void:
	var ev := _event()
	var boss: Enemy = ENEMY_SCENE.instantiate()
	boss.data = load("res://data/enemies/waegun_commander.tres")
	add_child(auto_free(boss))
	boss.set_physics_process(false)
	var v := ev.host.view_rect()
	boss.global_position = v.position + v.size * Vector2(0.95, 0.3)
	ev.begin_warn()
	for p: PalisadePlan.Piece in ev.show_node._ships.wall:
		if p.at.x < v.size.x * 0.9:
			assert_float(p.side).is_equal(1.0)


## 영웅이 달려 화면이 움직여도: 튕긴 몸마다 그 밑에 토막이 그때 솟는다 (줄이 지나간 뒤에 들어온 졸병도). 먼저 선 토막은 번호가 그대로고, 두 번째 판도 처음처럼.
func test_every_tossed_body_has_wood_under_it_while_the_hero_runs() -> void:
	for run: Vector2 in [Vector2.ZERO, Vector2(0, -520), Vector2(0, 520), Vector2(520, 0)]:
		var ev := _event()
		ev.set_physics_process(false)
		var v := ev.host.view_rect()
		for p in _foes(14, v.size * 1.5):
			_soldier(v.position - v.size * 0.25 + p)
		for off: Vector2 in [Vector2(-60, 20), Vector2(60, 30), Vector2(10, -45), Vector2(20, 90)]:  # 영웅 곁: 처음엔 토막이 없다
			_soldier(ev.host.player.global_position + off)
		var pushed := _soldier(v.position + v.size * Vector2(0.8, 0.1))
		ev.begin_warn()
		var show := ev.show_node
		var painter: RefCounted = show._ships
		var ids := {}
		var seen := {}
		var fell := 0
		for k in range(-89, 1):
			var u := k / 60.0
			ev.host.player.global_position += run / 60.0
			show.u = u
			if pushed.health.is_alive():
				pushed.global_position.y += 3.0
			ev.sweep.tick(u)
			var ground := {}
			for one: Array in ev.sweep._air:
				if not seen.has(one[0]):
					seen[one[0]] = true
					ground[one[0]] = (instance_from_id(one[0]) as Enemy).global_position
			painter.paint(AllyShow.Part.HULL)
			for id: int in ground:
				var at: Vector2 = ground[id] - painter.pin(0)
				if Plan.near(_d(), at + Vector2(0, 10), painter._hero() - painter.pin(0)):
					continue
				fell += 1
				assert_bool(painter.wall.any(func(q: PalisadePlan.Piece) -> bool: return absf(q.at.x - at.x) < _d().wood.size.x and absf(q.at.y - at.y) < 86.0 and q.up_u <= u + 0.12)).override_failure_message("달림 %s u %.2f: 튕긴 몸 %s 밑에 목책이 없다" % [run, u, at]).is_true()
			for i in painter.wall.size() - 1:
				assert_float(painter.wall[i].at.y).is_less_equal(painter.wall[i + 1].at.y)
			for q: PalisadePlan.Piece in painter.wall:
				assert_bool(ids.get(q.id, q) == q).is_true()
				ids[q.id] = q
			ev.sweep.fly(1.0 / 60.0)
		assert_int(fell).is_greater(2)
		ev.begin_warn()
		assert_int(painter.wall.size()).is_between(1, _d().most)
		assert_float(painter.wall[0].up_u).is_less_equal(0.0)
		ev.host.free()
		for e in get_tree().get_nodes_in_group(Enemy.GROUP):
			e.free()


## 부서진 배처럼 큰 소품 그림은 목책이 가로지르지 않는다 (밑동보다 앞에만 선다). 거기 선 졸병은 군사가 맡고, 토막 크기는 하나로 고르다.
func test_fence_leaves_the_wreck_clear_and_pieces_match() -> void:
	var d := _d()
	var size := Vector2(720, 1280)
	var boat := Rect2(80, 560, 300, 350)
	var foes := _foes(20, size)
	foes.append(Vector2(230, 800))
	var none := Vector2(-999, -999)
	var props: Array[Rect2] = [boat]
	var wall := Plan.pieces(d, EVENT.sweep, foes, size, none, _out, props)
	assert_int(wall.size()).is_greater(10)
	assert_int(wall.size()).is_less(Plan.pieces(d, EVENT.sweep, foes, size, none, _out).size())
	for p in wall:
		assert_float(p.size).is_between(0.95, 1.05)
		if absf(p.at.x - 230.0) < 150.0:
			assert_bool(p.at.y >= boat.end.y or p.at.y < boat.position.y + 40.0 or absf(p.at.x - 230.0) > 125.0).override_failure_message("배를 가로지름 %s" % p.at).is_true()
	assert_bool(wall.any(func(p: PalisadePlan.Piece) -> bool: return p.at.x > 440.0 and p.at.y > 600.0 and p.at.y < 900.0)).is_true()
	var men := Plan.men(d, EVENT.sweep, foes, size, none, 1.5, wall, props)
	assert_bool(men.any(func(o: Array) -> bool: return o[1] >= 0 and Plan.blocked(d, foes[o[1]] + Vector2(0, 10), props))).is_true()
	var arena: Arena = auto_free(preload("res://scripts/world/arena.gd").new())
	add_child(arena)
	arena.apply_theme(load("res://data/stages/tsushima_1419.tres"))
	assert_bool(arena.occluders.pictures().any(func(r: Rect2) -> bool: return r.has_point(Vector2(-235, 250)) and is_equal_approx(r.end.y, 350.0))).is_true()
	assert_object(arena.hazards.obstacles.get_parent()).is_same(arena)
