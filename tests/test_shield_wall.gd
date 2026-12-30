extends GdUnitTestSuite
## 방패 벽 (12-29 사용자 "방패도 대형쌓고 앞에선 안뚤리고 질기고"): 어깨를 맞댄 줄, 앞은 기술로만, 무너진 틈과 메움, 활은 한 줄만.

const DT := 1.0 / 60.0
const ID := "yodong_shieldman"

var hero: Player
var sp: EnemySpawner
var now := 100.0


func before_test() -> void:
	hero = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	hero.add_child(h)
	add_child(hero)
	hero.set_physics_process(false)
	hero.health.max = 100000
	hero.health.current = 100000
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.target = hero
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	AttackTokens.clear()
	CommanderFormation.reset()
	now = 100.0
	EnemyAttack.clock = func() -> float: return now


func after_test() -> void:
	AttackTokens.clear()
	CommanderFormation.reset()
	BossSim.reset_globals()


func _put(id: String, at: Vector2) -> Enemy:
	var e: Enemy = sp.spawn_at(load("res://data/enemies/%s.tres" % id), at)
	e.global_position = at
	e.set_physics_process(false)
	return e


func _step(list: Array, secs: float) -> void:
	for i in int(secs / DT):
		now += DT
		for e: Enemy in list:
			if is_instance_valid(e) and not e.health.is_dead():
				e._physics_process(DT)


## 흩어져 나온 방패병 n과 졸병 넷.
func _crew(n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append(_put(ID, Vector2(-180 + 120 * i, -470 - 40 * (i % 2))))
	for x: float in [-150.0, -50.0, 50.0, 150.0]:
		out.append(_put("waegun_soldier", Vector2(x, -620)))
	return out


func _wall(list: Array) -> ShieldBand:
	return ShieldMarch.band_of(list[0])


func test_shields_stand_shoulder_to_shoulder_with_the_men_behind() -> void:
	var g := _crew(4)
	_step(g, 2.6)
	var b := _wall(g)
	assert_object(b).is_not_null()
	assert_int(b.shields.size()).is_equal(4)
	var side := b.front.orthogonal()
	for i in 3:
		var off := b.shields[i + 1].global_position - b.shields[i].global_position
		assert_float(off.dot(side)).is_between(ShieldMarch.DATA.wall_gap - 22.0, ShieldMarch.DATA.wall_gap + 22.0)
		assert_float(absf(off.dot(b.front))).is_less(25.0)
	for o in b.men:
		assert_float((o.global_position - b.at).dot(b.front)).is_less(-30.0)


func test_no_more_than_four_and_a_late_one_joins_the_end() -> void:
	var g := _crew(3)
	_step(g, 1.0)
	assert_int(_wall(g).shields.size()).is_equal(3)
	g.append(_put(ID, Vector2(250, -520)))
	g.append(_put(ID, Vector2(-260, -560)))
	_step(g, 0.6)
	assert_int(_wall(g).shields.size()).is_equal(4)


func test_it_pushes_on_until_it_reaches_the_hero() -> void:
	var g := _crew(3)
	_step(g, 14.0)
	var b := _wall(g)
	assert_object(b).is_not_null()
	assert_float(b.at.length()).is_less(200.0)
	assert_bool(ShieldMarch.bound(g[3])).is_false()  # 졸병은 벽 뒤에 갇혀 있지 않는다


## 게임에서는 나무 차례로 돈다 (앞 방패가 늘 맨 뒤, ShieldWall._stack): 그래도 벽은 밀고 오고 영웅 쪽으로 돈다 (12-30: 0초만 흘러 멈춰 있었다).
func test_it_walks_and_turns_when_the_lead_shield_ticks_last() -> void:
	var g := _crew(4)
	_tree_step(2.6)
	var b := _wall(g)
	for s: Enemy in b.shields.slice(1):
		assert_int(s.get_index()).is_less(b.shields[0].get_index())
	var from := b.at.length()
	var turned := b.front
	hero.global_position = Vector2(300, 0)
	_tree_step(1.0)
	assert_float(rad_to_deg(absf(turned.angle_to(b.front)))).is_greater(5.0)
	hero.global_position = Vector2.ZERO
	_tree_step(11.0)
	assert_float(from).is_greater(350.0)
	assert_float(b.at.length()).is_less(200.0)
	assert_int(b.shields.size()).is_equal(4)


func _tree_step(secs: float) -> void:
	for i in int(secs / DT):
		now += DT
		for e in sp.get_children():
			if e is Enemy and not (e as Enemy).health.is_dead():
				(e as Enemy)._physics_process(DT)


## 첫 무리로 나오는 방패병은 영웅의 위나 아래 한쪽에 나란히 모여 나온다. 졸병과 막힌 자리는 뽑은 자리 그대로.
func test_the_shields_of_a_wave_rise_side_by_side() -> void:
	var d := load("res://data/enemies/%s.tres" % ID) as EnemyData
	var xs: Array[float] = []
	for at: Vector2 in [Vector2(300, -40), Vector2(-300, 90), Vector2(10, 300), Vector2(200, 200)]:
		var e := _put(ID, ShieldWall.place(sp, d, at, Vector2.ZERO))
		SpawnEntry.begin_rise(e, 0.45)
		assert_float(e.global_position.y).is_equal_approx(-ShieldMarch.DATA.wall_from, 1.0)
		xs.append(e.global_position.x)
	xs.sort()
	for i in 3:
		assert_float(xs[i + 1] - xs[i]).is_equal_approx(ShieldMarch.DATA.wall_gap, 1.0)
	assert_vector(ShieldWall.place(sp, load("res://data/enemies/waegun_soldier.tres"), Vector2(33, 44), Vector2.ZERO)).is_equal(Vector2(33, 44))
	sp.blocked_check = func(_p: Vector2, _r: float) -> bool: return true
	assert_vector(ShieldWall.place(sp, d, Vector2(33, 44), Vector2.ZERO)).is_equal(Vector2(33, 44))


## 평타는 3타째까지 몇 번이든 앞에서 막히고, 기술은 한 번에 무너뜨린다.
func test_the_front_falls_to_a_skill_not_to_the_blade() -> void:
	var g := _crew(3)
	_step(g, 2.6)
	var s: Enemy = _wall(g).shields[1]
	for i in 12:
		now += 0.2
		ShieldBlock.on_hit(s, now, i % 3 == 2)
	assert_bool(ShieldGrunt.is_down(s, now)).is_false()
	BossSkillBreak.mark(s, BossSkillBreak.Kind.SKILL)
	ShieldBlock.on_hit(s, now)
	BossSkillBreak.clear(s)
	assert_bool(ShieldGrunt.is_down(s, now)).is_true()


## 무리에 들지 않은 방패병은 예전 그대로 센 타 한 번에 내려간다.
func test_a_lone_shield_keeps_the_old_rule() -> void:
	var s := _put(ID, Vector2(0, -100))
	s.set_meta(ShieldBlock.FACE, Vector2.DOWN)
	ShieldBlock.on_hit(s, now, true)
	assert_bool(ShieldGrunt.is_down(s, now)).is_true()


## 가운데가 무너지면 그 자리가 비고, 조금 뒤 옆 방패가 메운다. 다 무너지면 흩어진다.
func test_a_gap_opens_and_the_neighbours_close_it() -> void:
	var g := _crew(3)
	_step(g, 2.6)
	var b := _wall(g)
	var left: Enemy = b.shields[0]
	var right: Enemy = b.shields[2]
	ShieldGrunt.drop(b.shields[1], now, 2.0)
	_step(g, 0.5)
	assert_int(b.shields.size()).is_equal(2)
	assert_float(left.global_position.distance_to(right.global_position)).is_greater(ShieldMarch.DATA.wall_gap * 1.6)
	_step(g, 2.0)
	assert_float(left.global_position.distance_to(right.global_position)).is_less(ShieldMarch.DATA.wall_gap * 1.35)
	for s in b.shields.duplicate():
		ShieldGrunt.drop(s, now, 2.0)
	_step(g, DT * 1.5)
	for e: Enemy in g:
		assert_bool(ShieldMarch.bound(e)).is_false()


## 선 방패 사이로 걸어서는 못 들어간다. 옆걸음과 뒤로 돈 자리는 막지 않는다.
func test_the_hero_cannot_walk_through_a_standing_shield() -> void:
	var g := _crew(3)
	_step(g, 2.6)
	var b := _wall(g)
	var s: Enemy = b.shields[1]
	hero.global_position = s.global_position + b.front * 30.0
	_step(g, 0.3)
	assert_float((hero.global_position - s.global_position).dot(b.front)).is_greater(ShieldMarch.DATA.wall_keep - 8.0)
	var back := s.global_position - b.front * 60.0
	hero.global_position = back
	_step(g, DT * 1.5)
	assert_vector(hero.global_position).is_equal_approx(back, Vector2.ONE)


## 무너진 방패는 뒤로 밀려나 줄에 틈이 난다.
func test_a_fallen_shield_is_thrown_back_out_of_the_line() -> void:
	var g := _crew(3)
	_step(g, 2.6)
	var b := _wall(g)
	var s: Enemy = b.shields[1]
	ShieldWall.fall(s, now)
	_step(g, 0.4)
	assert_float((s.global_position - b.at).dot(b.front)).is_less(-25.0)


## 옆으로 돌아가면 가까운 끝 방패부터 열린다 (벽 전체가 한 번에 무너지지는 않는다).
func test_going_round_opens_the_near_end_first() -> void:
	var g := _crew(4)
	_step(g, 2.6)
	var b := _wall(g)
	var end: Enemy = b.shields[3]
	hero.global_position = end.global_position + b.front.orthogonal() * 110.0 - b.front * 60.0
	_step(g, 0.5)
	assert_bool(ShieldGrunt.is_down(end, now)).is_true()
	assert_int(b.shields.size()).is_equal(3)


## 벽이 서 있는 동안 보통에서는 한 줄만 쏜다. 어려움부터는 그대로.
func test_only_one_line_shoots_while_the_wall_stands() -> void:
	var g := _crew(3)
	_step(g, 1.0)
	var d := load("res://data/formations/yodong_bowman_arc.tres") as FormationData
	var one := FormationBrain.new(d, sp, Vector2(0, -560), Vector2.DOWN)
	var two := FormationBrain.new(d, sp, Vector2(0, 560), Vector2.UP)
	sp.formations.append_array([one, two])
	assert_bool(ShieldWall.mutes(one)).is_false()
	assert_bool(ShieldWall.mutes(two)).is_true()
	sp.difficulty_mode = 1
	assert_bool(ShieldWall.mutes(two)).is_false()
	sp.difficulty_mode = 0
	ShieldMarch.clear()
	assert_bool(ShieldWall.mutes(two)).is_false()
	sp.formations.clear()


func test_nobody_in_the_wall_is_faster_than_its_own_walk() -> void:
	var g := _crew(4)
	for i in 240:
		_step(g, DT * 1.01)
		for e: Enemy in g:
			assert_float((e.velocity - e.knockback).length()).is_less_equal(e.move_speed * e.speed_scale() + 1.0)


## 겹쳐 그리는 차례: 뒤 사람 → 방패들. 아래를 볼 때 왼쪽 사람이 오른쪽 사람을 덮는다 (방패 든 쪽). 다른 적의 차례는 그대로.
func test_the_shield_side_is_drawn_over_the_neighbour() -> void:
	var g := _crew(4)
	var last := _put("waegun_soldier", Vector2(900, 900))
	_step(g, 2.6)
	var b := _wall(g)
	for i in 3:
		assert_int(b.shields[i].get_index()).is_greater(b.shields[i + 1].get_index())
	for o in b.men:
		assert_int(o.get_index()).is_less(b.shields[3].get_index())
	assert_int(last.get_index()).is_equal(sp.get_child_count() - 1)
	assert_vector(ShieldMarch.look(b.shields[0], Vector2(0.4, 0.9).normalized())).is_equal_approx(Vector2.DOWN.rotated(PI / 4.0), Vector2.ONE * 0.01)
	assert_int(ShieldPose.cell(b.shields[0], false)).is_between(-1, 0)
	assert_int(ShieldPose.cell(b.shields[0], true)).is_equal(-1)  # 치는 동안은 제 예고 동작


## 앞길의 돌은 줄 전체가 함께 비켜 간다: 걷는 내내 옆 사람과의 사이가 고르다.
func test_the_whole_line_goes_round_a_rock_together() -> void:
	var g := _crew(4)
	_step(g, 2.0)
	var b := _wall(g)
	var rock := b.at + b.front * 90.0
	sp.blocked_check = func(p: Vector2, r: float) -> bool: return p.distance_to(rock) < 30.0 + r
	for i in 40:
		_step(g, 0.05)
		for k in 3:
			var gap := b.shields[k + 1].global_position.distance_to(b.shields[k].global_position)
			assert_float(gap).is_between(ShieldMarch.DATA.wall_gap - 16.0, ShieldMarch.DATA.wall_gap + 16.0)
	for s in b.shields:
		assert_float(s.global_position.distance_to(rock)).is_greater(30.0)
	sp.blocked_check = Callable()


## 두 벽 사이에 끼어도 옆걸음으로 빠져나온다. 무너진 틈으로는 들어간다.
func test_the_hero_is_never_stuck_between_walls_and_may_enter_the_hole() -> void:
	var g := _crew(3)
	for x: float in [-60.0, 0.0, 60.0]:
		g.append(_put(ID, Vector2(x, 460)))
	_step(g, 7.0)
	var free := 0
	for i in 90:
		hero.global_position += Vector2.RIGHT * hero.move_speed * DT
		_step(g, DT * 1.01)
		if hero.global_position.x > 150.0:
			free = i
			break
	assert_int(free).is_greater(0)
	hero.global_position = Vector2(0, 60)
	var b := _wall(g)
	var s: Enemy = b.shields[1]
	var hole := s.global_position
	ShieldWall.fall(s, now)
	_step(g, DT * 2.0)
	hero.global_position = hole + b.front * 30.0
	_step(g, 0.1)
	assert_float((hero.global_position - hole).dot(b.front)).is_less(45.0)


## 막은 타에는 밀리지 않고, 한 번에 하나만 친다.
func test_blocked_hits_do_not_push_the_line_and_one_strikes_at_a_time() -> void:
	var g := _crew(4)
	_step(g, 2.6)
	var b := _wall(g)
	var s: Enemy = b.shields[1]
	var was := s.global_position - b.at
	for i in 10:
		s.knockback = -b.front * 500.0
		_step(g, 0.1)
	assert_vector(s.global_position - b.at).is_equal_approx(was, Vector2.ONE * 14.0)
	hero.global_position = b.at + b.front * 95.0
	var most := 0
	for i in 60:
		_step(g, 0.1)
		if _wall(g) == b:
			most = maxi(most, b.shields.filter(func(x: Enemy) -> bool: return x.attack.is_busy()).size())
	assert_int(most).is_equal(1)


## 독립 검토 12-29: 옮겨진 사람은 무리에서 빠져 줄을 끌고 가지 않는다.
func test_a_relocated_shield_leaves_the_wall() -> void:
	var g := _crew(4)
	_step(g, 2.6)
	var b := _wall(g)
	var s: Enemy = b.shields[3]
	EnemyUnstick.new().relocate(s, hero.global_position, 0.1)
	assert_bool(ShieldMarch.bound(s)).is_false()
	assert_int(b.shields.size()).is_equal(3)


## 넷을 넘는 방패병은 건너편에서 다음 벽으로 나온다.
func test_the_fifth_shield_rises_on_the_other_side() -> void:
	var d := load("res://data/enemies/%s.tres" % ID) as EnemyData
	var ys: Array[float] = []
	for i in 6:
		var e := _put(ID, ShieldWall.place(sp, d, Vector2(20, -300), Vector2.ZERO))
		SpawnEntry.begin_rise(e, 0.45)
		ys.append(signf(e.global_position.y))
	assert_array(ys).is_equal([-1.0, -1.0, -1.0, -1.0, 1.0, 1.0])


## 아직 오지 않은 방패의 빈 자리는 영웅을 밀지 않고, 옆에서 맞은 기술도 무너뜨린다.
func test_an_empty_place_does_not_push_and_a_skill_from_the_side_breaks() -> void:
	var g := _crew(3)
	_step(g, 2.6)
	var b := _wall(g)
	var s: Enemy = b.shields[1]
	s.global_position -= b.front * 200.0
	var at := ShieldWall.point(b, s) + b.front * 30.0
	hero.global_position = at
	ShieldWall._keep_out(b, hero, DT)
	assert_vector(hero.global_position).is_equal(at)
	var end: Enemy = b.shields[2]
	end.set_meta(ShieldBlock.FACE, (end.global_position - hero.global_position).normalized())
	BossSkillBreak.mark(end, BossSkillBreak.Kind.SKILL)
	ShieldBlock.on_hit(end, now)
	BossSkillBreak.clear(end)
	assert_bool(ShieldGrunt.is_down(end, now)).is_true()


## 영웅이 풀숲에 숨어 적이 미끼를 겨눠도 (GrassHide) 벽은 풀리지 않고, 기술은 그대로 무너뜨린다.
func test_the_wall_holds_while_the_hero_hides_in_the_grass() -> void:
	var g := _crew(4)
	_step(g, 2.6)
	var b := _wall(g)
	var decoy := auto_free(Node2D.new()) as Node2D
	add_child(decoy)
	for e: Enemy in g:
		e.target = decoy
	_step(g, 2.0)
	assert_object(_wall(g)).is_same(b)
	for i in 3:
		assert_float(b.shields[i + 1].global_position.distance_to(b.shields[i].global_position)).is_between(40.0, 72.0)
	var s: Enemy = b.shields[1]
	ShieldWall.fall(s, now)
	_step(g, 0.1)
	assert_int(b.shields.size()).is_equal(3)
	for e: Enemy in g:
		e.target = hero
	_step(g, 0.2)
	assert_object(_wall([b.shields[0]])).is_same(b)
