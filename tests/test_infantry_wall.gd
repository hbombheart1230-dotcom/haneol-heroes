extends GdUnitTestSuite
## 신라 고구려 원군 (33 → 36): 자료가 앞뒤 맞음, 세 무리가 다른 때에 뛰어들어 제 적 앞에 멈춰 딛고, 획이 닿는 때에 내지른다.

const EVENT := preload("res://data/stages/setpieces/silla_relief_host.tres")
const Plan := preload("res://scripts/world/hazards/infantry_wall_plan.gd")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HERO := preload("res://data/heroes/gwanggaeto.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const VIEWS: Array[Rect2] = [Rect2(100, 50, 660, 1468), Rect2(0, 0, 1057, 1170)]  # S20 · 폴드 안쪽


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


func _scene() -> InfantryWallSceneData:
	return EVENT.show.scene as InfantryWallSceneData


func test_data_is_consistent() -> void:
	assert_float(EVENT.fill_alpha.y).is_equal(0.0)  # 옛 바닥 번짐(옅은 원) 없음
	assert_object(EVENT.strike_vfx).is_null()  # 옛 흰 불똥 없음
	assert_bool(EVENT.show.body_under).override_failure_message("군사는 적 몸 아래 층").is_true()
	var d := _scene()
	assert_int(d.kinds.size()).is_equal(d.crowd.count)
	assert_int(d.kinds.size() % d.rests.size()).is_equal(0)
	assert_int(d.early.size()).is_equal(d.rests.size())
	assert_bool(EVENT.sweep.fell_plain).override_failure_message("영웅의 벼락 튐 없이").is_true()
	var kinds := {}
	for k in d.kinds:
		kinds[k] = true
	assert_int(kinds.size()).override_failure_message("군사 셋을 섞는다").is_equal(3)
	assert_int(d.fight_first + 12).is_less_equal(d.crowd.cells.x * d.crowd.cells.y)
	assert_int(d.tips.size()).is_equal(2)
	for t in d.tips:
		assert_float(t.y).override_failure_message("내지른 창끝은 머리보다 위").is_less(0.4)
	assert_int(EVENT.sweep.strokes.size()).is_equal(1)
	assert_vector(EVENT.sweep.fell_dir).is_equal(Vector2(0, -1))
	assert_float(EVENT.commander_scale).is_equal(0.5)
	assert_int(d.warm_textures().size()).is_equal(5)


## 앞 무리가 아래 적, 다음 무리가 그 너머를 맡고, 한 적에 한 사람. 무리가 이미 뛰어든 뒤에도 남은 군사끼리 빠짐없이 나눈다.
func test_groups_take_the_nearer_enemies_first() -> void:
	var d := _scene()
	for skip in 3:
		var idle: Array[InfantryWallPlan.Man] = []
		for m in Plan.men(d, Vector2.ZERO, VIEWS[0].size):
			if m.kind != 2 and m.group >= skip:
				idle.append(m)
		for n: int in [0, 1, 2, 5, 9, 15, 40]:
			var who := Plan.share(d, idle, n)
			var held := {}
			var last := -1
			for i in who.size():
				if who[i] < 0:
					continue
				assert_int(who[i]).is_between(last + 1, n - 1)  # 아래부터 차례로, 겹치지 않게
				last = who[i]
				held[who[i]] = true
			assert_int(held.size()).override_failure_message("적 %d" % n).is_equal(mini(n, idle.size()))


## 세 무리는 다른 때에 뛰어들어, 사람이 뛸 만한 빠르기로 달려, 창을 내지르기 전에 멈춰 딛는다. 멈춘 뒤 창끝은 겨눈 자리에 있다.
func test_they_arrive_plant_and_then_thrust() -> void:
	var d := _scene()
	var s := EVENT.sweep.strokes[0]
	for v in VIEWS:
		var firsts := PackedFloat32Array()
		firsts.resize(d.rests.size())
		firsts.fill(INF)
		for m in Plan.men(d, v.position, v.size):
			if m.kind == 2:
				continue
			m.hit = s.land_u(m.aim - v.position, v.size)
			var goal := Plan.stand(d, m)
			assert_float(goal.y).override_failure_message("적보다 아래에 선다: 적이 창끝 쪽에 보인다").is_greater(m.aim.y + 60.0)
			m.at = Plan.gate(d, m, goal, v)
			assert_float(m.at.y).is_greater(v.end.y)
			var u := Plan.leaves(d, m, m.at.y - goal.y)
			assert_float(u).override_failure_message("예고 안에 뛰어든다").is_greater(-EVENT.warn_time - 0.05)
			var was := m.at
			while not Plan.run(d, m, goal, u, Plan.DT, Vector2(-9999, 0)):
				assert_float((was - m.at).length()).is_less(d.speed.y * 1.1 * Plan.DT + 5.0)
				was = m.at
				u += Plan.DT
				if u > 0.0:
					break
			assert_float(u).override_failure_message("무리 %d: 내지르기(%.2f) 전에 멈춘다" % [m.group, m.hit]).is_less(m.hit - d.back * 0.5)
			firsts[m.group] = minf(firsts[m.group], m.hit - u)
			m.stood = true
			assert_vector(m.at + Plan.tip(d, m)).is_equal_approx(m.aim, Vector2(8, 2))
			assert_int(Plan.pose(d, m, m.hit - d.back * 0.5)).is_equal(Plan.Pose.BACK)
			assert_int(Plan.pose(d, m, m.hit)).is_equal(Plan.Pose.THRUST)
			var off := Plan.off_u(d, m)
			assert_float(off - m.hit).override_failure_message("내지르고 잠깐만 섰다가 나간다").is_between(0.3, 0.45)
			assert_int(Plan.pose(d, m, off - 0.05)).is_equal(Plan.Pose.GUARD)
			assert_float(Plan.seen(d, m, off)).is_equal(1.0)
			assert_float(Plan.seen(d, m, d.after)).override_failure_message("장면이 끝나기 전에 다 나간다").is_equal(0.0)
		for g in range(1, firsts.size()):
			assert_float(firsts[g - 1] - firsts[g]).override_failure_message("앞 무리가 더 일찍 와서 웅크린다").is_greater(0.1)


## 한 적에 둘이 붙거나 영웅이 곁에 있어도 서로 포개 서지 않는다.
func test_men_do_not_stand_in_each_other() -> void:
	var d := _scene()
	var men := Plan.men(d, Vector2.ZERO, VIEWS[0].size)
	var aim := Vector2(330, 500)
	var taken := PackedVector2Array()
	for i in 2:
		Plan.place(d, men[i], aim, taken, Vector2(-999, 0))
		var at := Plan.stand(d, men[i])
		for t in taken:
			assert_float(absf(t.x - at.x)).is_greater(45.0)
		taken.append(at)


## 물보라는 강가 바닥의 물 자리에서만: 들어오는 아래쪽 여울은 젖고, 가운데 땅과 다른 구역은 마른다.
func test_water_only_where_the_riverside_picture_has_it() -> void:
	var d := _scene()
	assert_int(d.water_floors.size()).is_equal(d.water_areas.size())
	var river := d.water_floors[0]
	assert_bool(ResourceLoader.exists(river)).is_true()
	assert_bool(Plan.wet(d, river, Vector2(200, 1400))).is_true()
	assert_bool(Plan.wet(d, river, Vector2(0, 600))).is_false()
	assert_bool(Plan.wet(d, river, Vector2(-300, 1450))).override_failure_message("바위를 디디면 땅").is_false()
	assert_bool(Plan.wet(d, "res://assets/backgrounds/silla_relief_field_camp.png", Vector2(200, 1400))).is_false()


## 적마다 맡은 군사 (없으면 null).
func _man(painter: RefCounted, foe: Enemy) -> InfantryWallPlan.Man:
	var got: InfantryWallPlan.Man = null
	for m: InfantryWallPlan.Man in painter.men:
		if m.foe == foe.get_instance_id():
			assert_object(got).override_failure_message("한 적에 한 사람").is_null()
			got = m
	return got


## 도중에 들어온 졸병도 한 사람이 맡아, 그 졸병이 쓰러지는 틱에 창을 내지르고 있다. 먼저 맡은 군사는 바뀌지 않는다.
func test_each_grunt_falls_to_his_own_thrust() -> void:
	var ev := _event()
	var v := ev.host.view_rect()
	var foes: Array[Enemy] = []
	for x: float in [0.2, 0.5, 0.8]:
		foes.append(_soldier(v.position + v.size * Vector2(x, 0.45)))
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	painter._march(-2.19)
	painter._march(-2.05)
	var running := {}
	for m: InfantryWallPlan.Man in painter.men:
		if m.out and m.foe:
			running[m] = m.foe
	assert_int(running.size()).is_greater(0)
	foes.append(_soldier(v.position + v.size * Vector2(0.35, 0.3)))
	var fell := 0
	for k in range(-122, 0):
		var u := k / 60.0
		ev.sweep.tick(u)
		painter._march(u)
		for foe in foes:
			if foe.has_meta("fell") or foe.health.is_alive():
				continue
			foe.set_meta("fell", true)
			fell += 1
			var m := _man(painter, foe)
			assert_object(m).override_failure_message("맡은 군사가 있다").is_not_null()
			assert_bool(m.waits).is_false()
			assert_bool(m.stood).is_true()
			assert_int(Plan.pose(_scene(), m, u)).is_equal(Plan.Pose.THRUST)
	assert_int(fell).is_equal(4)
	for m: InfantryWallPlan.Man in running:
		assert_int(m.foe).is_equal(running[m])


## 설 자리가 영웅과 겹치면 옆으로 비켜 받치거나 제자리에서 찌른다: 창끝이 빗나간 채 내지르는 군사는 없다.
func test_a_man_pushed_aside_by_the_hero_does_not_stab_beside() -> void:
	for x: float in [-120.0, -80.0, -40.0, 0.0, 40.0, 80.0, 120.0]:
		for y: float in [-460.0, -360.0, -260.0]:
			var ev := _event()
			_soldier(ev.host.player.global_position + Vector2(x, y))
			ev.begin_warn()
			var painter: RefCounted = ev.show_node._ships
			for k in range(-131, 0):
				painter._march(k / 60.0)
				for m: InfantryWallPlan.Man in painter.men:
					if m.foe and not m.waits and Plan.pose(_scene(), m, k / 60.0) == Plan.Pose.THRUST:
						assert_float((m.at + Plan.tip(_scene(), m)).distance_to(m.aim)).is_less(painter.MISS + 1.0)
			ev.host.free()
			for e in get_tree().get_nodes_in_group(Enemy.GROUP):
				e.free()


## 영웅과 겹쳐 서 있는 군사는 없다 (12-29 메인: 영웅이 깃발 군사 어깨에 올라탄 것처럼 보였다). 영웅이 어느 쪽으로 달려도 곧 비킨다.
func test_no_man_stands_on_the_hero() -> void:
	var d := _scene()
	for go: Vector2 in [Vector2.ZERO, Vector2(340, 0), Vector2(-340, 0), Vector2(0, 340), Vector2(0, -340), Vector2(240, 240)]:
		var ev := _event()
		var hero := ev.host.player as Node2D
		var v := ev.host.view_rect()
		for k in 14:
			_soldier(v.position + v.size * (Vector2(0.5, 0.5) + 0.4 * Vector2(sin(k * 2.4), cos(k * 1.7 + 0.6))))
		ev.begin_warn()
		var painter: RefCounted = ev.show_node._ships
		var stood := 0
		for k in range(-131, 72):
			var u := k / 60.0
			hero.global_position += go / 60.0
			painter._march(u)
			for m: InfantryWallPlan.Man in painter.men:
				if not m.stood or m.off or Plan.seen(d, m, u) <= 0.0:
					continue
				stood += 1
				var off := m.at - hero.global_position
				assert_bool(absf(off.x) < 80.0 and off.y > -70.0 and off.y < 125.0).override_failure_message("영웅 %s u %.2f: 군사가 %s에 겹쳐 섬" % [go, u, off]).is_false()
		assert_int(stood).is_greater(100)
		ev.host.free()
		for e in get_tree().get_nodes_in_group(Enemy.GROUP):
			e.free()


## 영웅이 먼저 쓰러뜨린 졸병 자리에는 헛창질하지 않는다. 너무 늦게 들어와 못 닿을 졸병도 (흙먼지만).
func test_no_thrust_at_empty_ground() -> void:
	var ev := _event()
	var v := ev.host.view_rect()
	var foe := _soldier(v.position + v.size * Vector2(0.5, 0.35))
	ev.begin_warn()
	var painter: RefCounted = ev.show_node._ships
	painter._march(-2.1)
	var m := _man(painter, foe)
	assert_object(m).is_not_null()
	foe.free()
	painter._march(-1.9)
	assert_int(painter.foes.size()).is_equal(0)
	assert_bool(m.waits).is_true()
	var late := _soldier(v.position + v.size * Vector2(0.4, 0.8))
	painter._march(-1.12)
	assert_object(_man(painter, late)).is_null()
	assert_int(painter.foes[late.get_instance_id()][2]).is_equal(-1)


## 달리는 군사가 겹쳐 있으면 벌어지고, 멈춰 디딘 군사는 안 밀린다.
func test_runners_ease_apart_and_planted_men_stay() -> void:
	var d := _scene()
	var men: Array[InfantryWallPlan.Man] = []
	for i in 3:
		var m := Plan.Man.new()
		m.at = Vector2(300.0 + 4.0 * i, 900.0)
		m.out = true
		m.stood = i == 0
		men.append(m)
	for k in 60:
		Plan.ease_apart(d, men, 1.0 / 60.0)
	assert_vector(men[0].at).is_equal(Vector2(300, 900))
	for pair: Array in [[0, 1], [0, 2], [1, 2]]:
		assert_float(absf(men[pair[0]].at.x - men[pair[1]].at.x)).is_greater(45.0)


## 군사가 멈춰 서는 자리는 큰 소품 꼭대기가 아니다: 영웅이 소품 곁을 달려도. 비켜 선 군사끼리도 포개지지 않는다.
func test_no_man_plants_himself_on_a_prop_top() -> void:
	var d := _scene()
	for go: Vector2 in [Vector2.ZERO, Vector2(200, 0), Vector2(-200, 0), Vector2(0, 200)]:
		var ev := _event()
		var hero := ev.host.player as Node2D
		var v := ev.host.view_rect()
		for k in 12:
			_soldier(v.position + v.size * (Vector2(0.5, 0.5) + 0.38 * Vector2(sin(k * 2.4), cos(k * 1.7 + 0.6))))
		ev.begin_warn()
		var painter: RefCounted = ev.show_node._ships
		painter.begin()
		painter._solid = [Rect2(v.position + v.size * Vector2(0.05, 0.55), Vector2(280, 300)), Rect2(hero.global_position + Vector2(60, 40), Vector2(160, 160))] as Array[Rect2]
		var stood := 0
		for k in range(-131, 20):
			hero.global_position += go / 60.0
			painter._march(k / 60.0)
			var here := painter.men.filter(func(m: InfantryWallPlan.Man) -> bool: return m.stood and not m.off) as Array
			stood += here.size()
			for i in here.size():
				for r: Rect2 in painter._solid:
					assert_bool(PropOccluders.on_top(here[i].at, r)).override_failure_message("%s u %.2f 소품 위 %s" % [go, k / 60.0, here[i].at - v.position]).is_false()
				for j in i:
					assert_float((here[i].at - here[j].at).length()).override_failure_message("%s u %.2f 포개짐" % [go, k / 60.0]).is_greater(20.0)
		assert_int(stood).is_greater(100)
		if go == Vector2.ZERO:
			assert_int(painter.men.filter(func(m: InfantryWallPlan.Man) -> bool: return m.kind != 2 and not m.waits).size()).is_greater(2)
		ev.host.free()
		for e in get_tree().get_nodes_in_group(Enemy.GROUP):
			e.free()
