extends GdUnitTestSuite
## 방패 벽은 가로로 선 한 줄이다 (12-30 영상: 겹친 한 덩어리·세로 행렬이었다): 한쪽에서 나란히 나오고, 하나하나 보이는 사이로, 다 선 뒤에 나아간다.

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


## 게임에서는 나무 차례로 돈다 (앞 방패가 늘 맨 뒤, ShieldWall._stack): 그래도 벽은 밀고 오고 영웅 쪽으로 돈다 (12-30: 0초만 흘러 멈춰 있었다).
func test_it_walks_and_turns_when_the_lead_shield_ticks_last() -> void:
	for i in 4:
		_put(ID, Vector2(-180 + 120 * i, -470 - 40 * (i % 2)))
	_put("waegun_soldier", Vector2(-50, -620))
	await _tree_step(2.6)
	var b := _band()
	for s: Enemy in b.shields.slice(1):
		assert_int(s.get_index()).is_less(b.shields[0].get_index())
	var from := b.at.length()
	var turned := b.front
	hero.global_position = Vector2(300, 0)
	await _tree_step(1.0)
	assert_float(rad_to_deg(absf(turned.angle_to(b.front)))).is_greater(5.0)
	hero.global_position = Vector2.ZERO
	await _tree_step(11.0)
	assert_float(from).is_greater(350.0)
	assert_float(b.at.length()).is_less(200.0)
	assert_int(b.shields.size()).is_equal(4)


## 물리 틀 안에서 굴린다: 밖이면 move_and_slide가 그리는 틀의 시간으로 걸어 한 걸음이 몇 배가 된다.
func _tree_step(secs: float) -> void:
	if not Engine.is_in_physics_frame():
		await get_tree().physics_frame
	for i in int(secs / DT):
		now += DT
		for e in sp.get_children():
			if e is Enemy and not (e as Enemy).health.is_dead():
				(e as Enemy)._physics_process(DT)


## 벽이 한 줄인가: 이웃 그림이 5분의 1 넘게 겹치지 않고 가로에서 35도 안.
func _is_line(b: ShieldBand) -> bool:
	var m := ShieldLineTally.measure(b.shields)
	return m["cover"] <= ShieldLineTally.COVER and m["tilt"] <= ShieldLineTally.TILT


func _band() -> ShieldBand:
	for b: ShieldBand in ShieldBand.of.values():
		if b.wall:
			return b
	return null


## 한 명씩 조금 뒤에 나와 앞사람이 다 솟은 뒤여도, 영웅이 그사이 걸어도 같은 줄이다.
func test_a_row_that_rises_one_by_one_is_still_one_row() -> void:
	var d := load("res://data/enemies/%s.tres" % ID) as EnemyData
	var xs: Array[float] = []
	for at: Vector2 in [Vector2(300, -40), Vector2(-300, 90), Vector2(10, 300), Vector2(200, 200)]:
		var e := _put(ID, ShieldRow.place(sp, d, at, hero.global_position))
		assert_float(e.global_position.y).is_equal_approx(-ShieldMarch.DATA.wall_from, 1.0)
		xs.append(e.global_position.x)
		now += 0.6
		hero.global_position += Vector2(40, 25)
	xs.sort()
	for i in 3:
		assert_float((xs[i + 1] - xs[i]) / (CommanderSpacing.data().bodies[StringName(ID)] as Vector4).x).is_between(0.8, 1.0)


## 넷이 설 데가 막혔으면 옆이나 건너편에서라도 한 줄로 나온다.
func test_a_blocked_side_moves_the_whole_row() -> void:
	var d := load("res://data/enemies/%s.tres" % ID) as EnemyData
	sp.blocked_check = func(p: Vector2, _r: float) -> bool: return p.y < 0.0
	for i in 4:
		assert_float(ShieldRow.place(sp, d, Vector2(20, -300), Vector2.ZERO).y).is_equal_approx(ShieldMarch.DATA.wall_from, 1.0)
	sp.blocked_check = Callable()


## 셋은 위, 하나는 아래에서 시작해도 위쪽 줄로 모이고, 영웅을 뚫고 지나가지 않는다.
func test_a_straggler_from_the_other_side_comes_round_to_the_row() -> void:
	for x: float in [-90.0, 0.0, 90.0]:
		_put(ID, Vector2(x, -440))
	var lone := _put(ID, Vector2(40, 400))
	var near := INF
	for i in 80:
		await _tree_step(0.1)
		near = minf(near, lone.global_position.length())
	var b := _band()
	assert_int(b.shields.size()).is_equal(4)
	assert_float(lone.global_position.y).is_less(0.0)
	assert_float(near).is_greater(60.0)
	assert_bool(_is_line(b)).is_true()


## 옆에서 시작해도 세로 행렬이 아니라 영웅의 위나 아래에 가로로 서고, 옆으로 돌아도 줄은 가로다.
func test_the_line_lies_across_the_screen_even_beside_the_hero() -> void:
	hero.global_position = Vector2(-330, -300)
	for y: float in [-470.0, -390.0, -310.0, -230.0]:
		_put(ID, Vector2(60, y))
	await _tree_step(5.0)
	var b := _band()
	assert_bool(_is_line(b)).override_failure_message(str(ShieldLineTally.measure(b.shields))).is_true()
	assert_float((hero.global_position - b.at).dot(b.front)).is_greater(0.0)
	for k in 20:  # 영웅이 둘레를 천천히 돈다 (방패 가까이는 안 간다)
		hero.global_position = b.at + Vector2.DOWN.rotated(-0.08 * k) * signf(b.front.y) * 330.0
		await _tree_step(0.1)
		assert_float(absf(rad_to_deg(Vector2(0, signf(b.front.y)).angle_to(b.front)))).is_less_equal(ShieldMarch.DATA.wall_tilt + 0.5)


## 줄이 서기 전에는 나아가지 않고, 1.5초 안에는 나아간다.
func test_it_waits_for_the_line_but_not_long() -> void:
	for x: float in [-200.0, -60.0, 80.0, 220.0]:
		_put(ID, Vector2(x, -430))
	var began := -1.0
	var from := Vector2.INF
	for i in 40:
		await _tree_step(0.1)
		var b := _band()
		if b and from == Vector2.INF:
			from = b.at
			began = now
		elif b and b.phase == ShieldMarch.Phase.GATHER:
			assert_vector(b.at).is_equal_approx(from, Vector2.ONE)
		elif b:
			break
	assert_float(now - began).is_between(0.5, ShieldMarch.DATA.wall_gather + 0.25)


## 영웅이 줄 뒤 멀리로 돌아가면 조금 뒤 제자리에서 돌아선다 (가로줄 그대로).
func test_the_line_turns_about_when_the_hero_stays_behind() -> void:
	for x: float in [-105.0, -35.0, 35.0, 105.0]:
		_put(ID, Vector2(x, -430))
	await _tree_step(2.0)
	var b := _band()
	hero.global_position = b.at + Vector2(0, -400)
	await _tree_step(0.5)
	assert_float(b.front.y).is_greater(0.0)
	await _tree_step(1.5)
	assert_float(b.front.y).is_less(0.0)
	assert_int(b.shields.size()).is_equal(4)
	assert_bool(_is_line(b)).is_true()


## 벽을 쌓는 물결은 방패 넷이 맨 먼저 나온다: 활 대형이 화면 자리를 먼저 차지하면 나머지가 한참 뒤에 딴 데서 걸어 들어왔다.
func test_the_four_shields_lead_their_wave() -> void:
	for id: String in ["yodong_402", "silla_relief_400", "four_garrisons_1443"]:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		var walls := 0
		for w: WaveData in st.waves.waves:
			var is_shield := func(d: EnemyData) -> bool: return d.behaviour != null and d.behaviour.blocks_dash
			if w.enemies.any(is_shield):
				walls += 1
				assert_bool(w.enemies.slice(0, 4).all(is_shield)).override_failure_message(id).is_true()
				for at in w.formation_after:
					assert_int(at).is_greater_equal(4)
		assert_int(walls).is_equal(3)


## 방패 하나가 화로에 걸려 못 나아가면 줄째 그쪽으로 맞춰 가로줄을 지킨다 (12-30 4군: 둘이 43도로 비스듬히 섰다).
func test_a_stuck_shield_does_not_tilt_the_line() -> void:
	var a := _put(ID, Vector2(-36, -430))
	var c := _put(ID, Vector2(36, -430))
	await _tree_step(2.0)
	for i in 150:  # c는 y -330 아래로 못 간다
		await _tree_step(DT)
		c.global_position.y = minf(c.global_position.y, -330.0)
	assert_float(rad_to_deg(absf(atan2(a.global_position.y - c.global_position.y, c.global_position.x - a.global_position.x)))).is_less(ShieldLineTally.TILT)


## 5·6번째 방패: 건너편이 막혔으면 첫 줄 위가 아니라 원래 뽑은 자리로 간다.
func test_the_fifth_shield_never_rises_on_the_first_row() -> void:
	var d := load("res://data/enemies/%s.tres" % ID) as EnemyData
	sp.blocked_check = func(p: Vector2, _r: float) -> bool: return p.y > 0.0
	for i in 4:
		ShieldRow.place(sp, d, Vector2(20, -300), Vector2.ZERO)
	for i in 2:
		assert_vector(ShieldRow.place(sp, d, Vector2(33, 44), Vector2.ZERO)).is_equal(Vector2(33, 44))
	sp.blocked_check = Callable()


## 같은 쪽에 벽이 둘이면 한 자리에 포개지지 않고 앞뒤로 선다.
func test_two_walls_on_one_side_stand_apart() -> void:
	for k in 6:
		_put(ID, Vector2(-108 + 72 * (k % 4), -430 - 150 * int(k / 4.0)))
	await _tree_step(14.0)
	var walls: Array = []
	for b: ShieldBand in ShieldBand.of.values():
		if b.wall and not walls.has(b):
			walls.append(b)
	assert_int(walls.size()).is_equal(2)
	assert_float(walls[0].at.distance_to(walls[1].at)).is_greater(100.0)


## 멈출 자리에 닿으면 곧 다시 방패를 세운다 (5초를 채우며 서 있지 않는다).
func test_the_wall_plants_when_it_arrives() -> void:
	for x: float in [-105.0, -35.0, 35.0, 105.0]:
		_put(ID, Vector2(x, -430))
	await _tree_step(12.0)
	var b := _band()
	var idle := 0.0
	var worst := 0.0
	for i in 480:
		await _tree_step(DT)
		idle = idle + DT if b.phase == ShieldMarch.Phase.MARCH else 0.0
		worst = maxf(worst, idle)
	assert_float(b.at.distance_to(hero.global_position)).is_between(80.0, 150.0)
	assert_float(worst).is_less(1.5)


## 영웅이 줄과 같은 높이로 옆에 멀리 있어도 벽은 멈춰 있지 않고 다시 가로막는다.
func test_a_hero_level_with_the_line_is_faced_again() -> void:
	hero.global_position = Vector2(-380, 0)
	_put(ID, Vector2(-36, -430))
	_put(ID, Vector2(36, -430))
	await _tree_step(2.0)
	var b := _band()
	hero.global_position = b.at + Vector2(-420, -30)
	await _tree_step(10.0)
	assert_float(absf(hero.global_position.x - b.at.x)).is_less(200.0)
