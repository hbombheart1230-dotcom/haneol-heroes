extends GdUnitTestSuite
## 적장 대형·간격·차례 (사용자 12-25 "너무 뭉쳐서 싸워"): CommanderFormation · CommanderTurn · MidEntrance.

const ENEMY := preload("res://scenes/enemy.tscn")

var _now := 0.0


func before_test() -> void:
	_now = 100.0
	EnemyAttack.clock = func() -> float: return _now
	CommanderMoves.reset()


func after_test() -> void:
	EnemyAttack.clock = Callable()
	CommanderSpacing.override = null
	CommanderMoves.reset()


func _foe(id: String, at: Vector2, hero: Node2D, root: Node2D) -> Enemy:
	var e := ENEMY.instantiate() as Enemy
	e.data = load("res://data/enemies/%s.tres" % id) as EnemyData
	e.target = hero
	e.ai_seed = root.get_child_count()
	e.position = at
	root.add_child(e)
	e.set_physics_process(false)
	return e


func _world() -> Array:
	var root: Node2D = auto_free(Node2D.new())
	add_child(root)
	var hero := Node2D.new()
	root.add_child(hero)
	return [root, hero]


## 그려진 몸 간격: 앞뒤 (키)로는 옆보다 더 떨어져야 하고, 똑바로 앞뒤면 옆으로 갈라 선다.
func test_part_push_uses_drawn_body() -> void:
	var gap := Vector2(100, 130)
	assert_vector(CommanderFormation.part_push(Vector2(101, 0), gap, true)).is_equal(Vector2.ZERO)
	assert_vector(CommanderFormation.part_push(Vector2(0, 131), gap, true)).is_equal(Vector2.ZERO)
	assert_float(CommanderFormation.part_push(Vector2(0, 101), gap, true).length()).is_greater(0.1)
	var a := CommanderFormation.part_push(Vector2(0, 60), gap, true)
	var b := CommanderFormation.part_push(Vector2(0, -60), gap, false)
	assert_float(a.x * b.x).is_less(0.0)


## 등록된 적장은 모두 그려진 몸 값이 있다 (새 적장이 표 없이 들어오면 여기서 걸린다).
func test_every_commander_has_a_drawn_body() -> void:
	var missing: Array[String] = []
	for f in DirAccess.get_files_at("res://data/enemies/"):
		var d := load("res://data/enemies/" + f.trim_suffix(".remap")) as EnemyData if f.contains(".tres") else null
		if d and (d.is_boss or d.is_elite or d.boss_feel) and d.sprite_sheet and not CommanderSpacing.data().bodies.has(d.id):
			missing.append(String(d.id))
	assert_array(missing).is_empty()


## 자리는 영웅의 한쪽 반 안이고, 이웃끼리 겹치지 않는다.
func test_rows_leave_one_side_open() -> void:
	for n in range(1, 6):
		for mid: bool in [false, true]:
			for step: float in [65.0, 32.0]:
				var a := CommanderFormation.row_angles(n, mid, step, 0.0)
				assert_int(a.size()).is_equal(n)
				for x in a:
					assert_float(absf(x)).is_less_equal(85.01)
				for i in range(1, n):
					assert_float(a[i] - a[i - 1]).is_greater(20.0)


func test_front_lies_along_the_long_axis() -> void:
	var f := CommanderFormation.front_of([Vector2(100, 100)], Vector2.ZERO, 0.55)
	assert_float(absf(f.y)).is_greater(absf(f.x))
	assert_vector(CommanderFormation.front_of([Vector2(100, 0)], Vector2(0, -200), 0.55)).is_equal_approx(Vector2.UP, Vector2(0.001, 0.001))


## 화면 옆으로 넘치는 자리는 앞뒤로 옮긴다 (거리는 그대로).
func test_fit_moves_depth_not_out_of_view() -> void:
	var p := CommanderFormation.fit(Vector2(320, -40), Vector2(330, 587), 60.0)
	assert_float(p.x).is_equal_approx(270.0, 0.01)
	assert_float(p.length()).is_equal_approx(Vector2(320, 40).length(), 0.5)
	assert_float(p.y).is_less(0.0)


## 대장이 자리를 덮으면 제 쪽으로 비킨 자리 (화면 안, 대장 타원 밖).
func test_slot_moves_beside_the_boss() -> void:
	var gap := Vector2(160, 230)
	var half := Vector2(330, 587)
	for boss: Vector2 in [Vector2(0, -170), Vector2(150, -60), Vector2(-120, 130)]:
		for side: float in [-1.0, 1.0]:
			var at := boss.normalized().rotated(0.6 * side) * 200.0
			var q := CommanderFormation.beside(at, boss, gap, half, 60.0)
			assert_float(((q - boss) / gap).length()).override_failure_message("%s %s" % [boss, side]).is_greater_equal(1.0)
			assert_float(absf(q.x)).is_less_equal(270.01)
	assert_vector(CommanderFormation.beside(Vector2(200, 0), Vector2(-200, 0), gap, half, 60.0)).is_equal(Vector2(200, 0))


## 걷기: 반대편 자리로 갈 때 영웅을 뚫지 않고 둘레를 돈다.
func test_walk_goes_around_the_hero() -> void:
	var d := CommanderSpacing.data()
	var me := Vector2(0, 200)
	for i in 400:
		me += CommanderFormation.walk_dir(me, Vector2(30, -200), 150.0, d) / 60.0
		assert_float(me.length()).is_greater(120.0)
	assert_float(me.distance_to(Vector2(30, -200))).is_less(40.0)


## 진짜 적 셋: 한 자리에 뭉쳐 있어도 몇 초 안에 그려진 몸이 겹치지 않게 벌어진다. 끄면 (12-10) 자리가 없다.
func test_three_spread_from_a_pile() -> void:
	var w := _world()
	var foes: Array[Enemy] = []
	for id: String in ["waegun_elite", "waegun_gunner_captain", "waegun_drummer"]:
		foes.append(_foe(id, Vector2(10 * foes.size(), -220), w[1], w[0]))
	for i in 300:
		_now += 1.0 / 60.0
		for e in foes:
			CommanderFormation.refresh(get_tree(), w[1])
			e.global_position += CommanderFormation.parting(e) * 150.0 / 60.0
	for i in 3:
		for j in range(i + 1, 3):
			var gap := CommanderFormation.gap_of(foes[i], foes[j])
			assert_float(((foes[i].global_position - foes[j].global_position) / gap).length()).is_greater(0.9)


## 공격 뒤 벌어지기: 회복 앞 절반은 친 자세로 서 있고, 뒤에는 걷는 그림으로 벌어진다 (자세 그대로 밀리지 않게).
func test_settle_walks_not_slides() -> void:
	var w := _world()
	var a := _foe("waegun_elite", Vector2(0, -200), w[1], w[0])
	_foe("jurchen_elite", Vector2(30, -200), w[1], w[0])
	a.attack.state = EnemyAttack.State.RECOVER
	a.attack._recover_total = 1.0
	a.attack._timer = 0.9
	assert_vector(CommanderFormation.settle(a)).is_equal(Vector2.ZERO)
	a.attack._timer = 0.3
	assert_float(CommanderFormation.settle(a).x).is_less(-50.0)
	assert_str(EnemySprite.pose_anim(a)).is_equal("run")


## 차례: 다른 적장이 근접 예고 중이면 새 근접 예고를 미루고, 끝나면 푼다. 대장은 기다리지 않는다.
func test_one_melee_tell_at_a_time() -> void:
	var w := _world()
	var a := _foe("waegun_elite", Vector2(-150, -150), w[1], w[0])
	var b := _foe("jurchen_elite", Vector2(150, -150), w[1], w[0])
	assert_bool(CommanderSpacing.holds(b)).is_false()
	a.attack.state = EnemyAttack.State.WINDUP
	a.attack._timer = 0.6
	assert_bool(CommanderSpacing.holds(b)).is_true()
	a.attack.state = EnemyAttack.State.READY
	assert_bool(CommanderSpacing.holds(b)).is_false()


## 돌진은 한 번에 하나: 다른 적장의 돌진이 끝나고 rush_gap초 뒤에 풀린다. 돌진 아닌 수는 이 규칙으로 안 미룬다.
func test_one_rush_at_a_time() -> void:
	var w := _world()
	var a := _foe("waegun_elite", Vector2(-150, -150), w[1], w[0])
	var b := _foe("jurchen_elite", Vector2(150, -150), w[1], w[0])
	for e: Enemy in [a, b]:
		e.attack.data = e.attack.data.duplicate() as EnemyAttackData
		e.attack.data.kind = EnemyAttackData.Kind.CHARGE
	a.attack.state = EnemyAttack.State.WINDUP
	CommanderFormation.refresh(get_tree(), w[1])
	assert_bool(CommanderTurn.rush_busy(b, _now)).is_true()
	assert_bool(CommanderTurn.rush_busy(a, _now)).is_false()
	a.attack.state = EnemyAttack.State.RECOVER
	_now += 0.4
	assert_bool(CommanderSpacing.holds(b)).is_true()
	_now += CommanderSpacing.data().rush_gap
	assert_bool(CommanderTurn.rush_busy(b, _now)).is_false()


## 이어치기·대장과 때가 겹치면 나중에 칠 중장의 예고가 느리게 찬다. 대장 예고는 그대로.
func test_clashing_tells_drift_apart() -> void:
	var w := _world()
	var mid := _foe("waegun_elite", Vector2(-150, -150), w[1], w[0])
	var boss := _foe("waegun_commander", Vector2(0, -250), w[1], w[0])
	for e: Enemy in [mid, boss]:
		e.attack.state = EnemyAttack.State.WINDUP
		e.attack._windup_total = 1.0
	mid.attack._timer = 0.9
	boss.attack._timer = 0.8
	CommanderFormation.refresh(get_tree(), w[1])
	for i in 6:
		_now += 0.1
		CommanderFormation.refresh(get_tree(), w[1])
	assert_float(boss.attack._timer).is_equal_approx(0.8, 0.001)
	assert_float(mid.attack._timer).is_greater(1.0)
	mid.attack.cancel()
	boss.attack.cancel()


## 진짜 틱: 대장과 중장 하나가 둘 다 예고 중이어도 셈이 돈다 (EnemySteer.busy가 부른다).
func test_stagger_runs_when_all_are_winding_up() -> void:
	var w := _world()
	var mid := _foe("waegun_elite", Vector2(-150, -150), w[1], w[0])
	var boss := _foe("waegun_commander", Vector2(0, -250), w[1], w[0])
	for e: Enemy in [mid, boss]:
		e.attack.state = EnemyAttack.State.WINDUP
		e.attack._windup_total = 1.0
	mid.attack._timer = 0.9
	boss.attack._timer = 0.8
	for i in 6:
		_now += 1.0 / 60.0
		EnemySteer.busy(mid)
		EnemySteer.busy(boss)
	assert_float(mid.attack._timer).is_greater(0.93)
	assert_float(boss.attack._timer).is_equal_approx(0.8, 0.001)


## 뒷줄 자리는 쥔 공격이 닿는 거리 안 (사임당 칼 거리 230, 북잡이 사거리 210).
func test_back_row_stays_in_reach() -> void:
	var w := _world()
	for id: String in ["cc_beetle_drummer", "waegun_drummer", "waegun_gunner_captain"]:
		var e := _foe(id, Vector2(0, -200), w[1], w[0])
		assert_float(CommanderFormation.back_dist(e, 275.0)).override_failure_message(id).is_less_equal(maxf(e.attack.data.trigger_range - 20.0, e.data.preferred_range))


## 아무리 막혀도 hold_max초 뒤에는 나간다 (때만 안 겹치면).
func test_nobody_waits_forever() -> void:
	var w := _world()
	var a := _foe("waegun_elite", Vector2(-150, -150), w[1], w[0])
	var b := _foe("jurchen_elite", Vector2(150, -150), w[1], w[0])
	a.attack.state = EnemyAttack.State.WINDUP
	a.attack._timer = 9.0
	var out := -1.0
	for i in 200:
		_now += 1.0 / 60.0
		if not CommanderSpacing.holds(b):
			out = i / 60.0
			break
	assert_float(out).is_between(1.5, 2.3)


## 한 바퀴: 둘 다 한 번씩 치면 round_rest초 새 예고가 없다가 풀린다.
func test_round_ends_with_a_short_rest() -> void:
	var w := _world()
	var a := _foe("waegun_elite", Vector2(-150, -150), w[1], w[0])
	var b := _foe("jurchen_elite", Vector2(150, -150), w[1], w[0])
	assert_bool(CommanderSpacing.holds(a)).is_false()
	for e: Enemy in [a, b]:
		_now += 0.1
		e.attack.strikes += 1
		CommanderFormation.refresh(get_tree(), w[1])
	assert_bool(CommanderSpacing.holds(a)).is_true()
	for i in 10:
		_now += CommanderSpacing.data().round_rest / 9.0
		CommanderFormation.refresh(get_tree(), w[1])
	assert_bool(CommanderSpacing.holds(a)).is_false()


## 등장: 열두 전장의 중장 셋이 화면 안, 한쪽 반에, 서로 120px 넘게.
func test_mid_entrance_places() -> void:
	var d := CommanderSpacing.data()
	for f in DirAccess.get_files_at("res://data/stages/"):
		var st := load("res://data/stages/" + f.trim_suffix(".remap")) as StageTheme if f.contains(".tres") else null
		if st == null or st.waves == null:
			continue
		var g: Array = []
		for wd: WaveData in st.waves.waves:
			g = wd.elite_group if wd.elite_group.size() >= 2 else g
		if g.size() < 2:
			continue
		var out := MidEntrance.offsets(g, Vector2.UP, d).map(func(o: Vector2) -> Vector2: return CommanderFormation.fit(o, Vector2(330, 587), d.view_pad))
		for i in out.size():
			assert_float(out[i].y).override_failure_message("%s %d" % [f, i]).is_less(0.0)
			for j in range(i + 1, out.size()):
				assert_float(out[i].distance_to(out[j])).override_failure_message("%s %d-%d" % [f, i, j]).is_greater(d.enter_apart)
