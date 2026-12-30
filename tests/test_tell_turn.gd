extends GdUnitTestSuite
## 예고 차례 (TellTurn) · 큰 몸 (EnemyData.big_body): 사용자 12-28 "아직도 중장들 너무 뭉치고 공격이 겹쳐".

const ENEMY := preload("res://scenes/enemy.tscn")

var _now := 0.0
var _root: Node2D
var _hero: Player


func before_test() -> void:
	_now = 100.0
	EnemyAttack.clock = func() -> float: return _now
	CommanderMoves.reset()
	EnemyAttack.active_windups = 0
	_root = auto_free(Node2D.new())
	add_child(_root)
	_hero = Player.new()
	_root.add_child(_hero)
	_hero.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.clock = Callable()
	TellTurn.override = null
	EnemyAttack.active_windups = 0
	CommanderMoves.reset()


func _foe(id: String, at: Vector2, mode: int = 0) -> Enemy:
	var e := ENEMY.instantiate() as Enemy
	e.data = load("res://data/enemies/%s.tres" % id) as EnemyData
	e.target = _hero
	e.ai_seed = _root.get_child_count()
	e.difficulty_mode = mode
	e.position = at
	_root.add_child(e)
	e.set_physics_process(false)
	return e


## 이 차례 문을 지나 막 시작한 예고 (left초 뒤 침).
func _tell(e: Enemy, left: float, passed: bool = true) -> void:
	assert_bool(e.attack.begin_windup(e.global_position, _hero)).is_true()
	e.attack._timer = left
	if passed:
		e.set_meta(TellTurn.PASS, e.attack.windup_serial)


## 뿌리: 등록된 몹 가운데 버티는 큰 몸 (super_armor)은 모두 간격·차례를 받고 그려진 몸 값이 있다 (새 무사가 표 없이 들어오면 걸린다).
func test_every_big_body_is_registered() -> void:
	var missing: Array[String] = []
	for f in DirAccess.get_files_at("res://data/enemies/"):
		var d := load("res://data/enemies/" + f.trim_suffix(".remap")) as EnemyData if f.contains(".tres") else null
		if d == null or not d.sprite_sheet:
			continue
		var big := d.big_body or d.is_boss or d.is_elite or d.boss_feel != null
		if (d.super_armor and not big) or (d.big_body and not CommanderSpacing.data().bodies.has(d.id)):
			missing.append(String(d.id))
	assert_array(missing).is_empty()


## 무사는 큰 몸이지만 적장은 아니다 (적장 대형 자리·기술은 그대로 정예만).
func test_heavy_is_big_not_commander() -> void:
	var h := _foe("waegun_heavy", Vector2(0, -150))
	assert_bool(CommanderSpacing.is_big(h)).is_true()
	assert_bool(CommanderSpacing.spaces(h)).is_false()
	assert_bool(CommanderSpacing.is_big(_foe("waegun_soldier", Vector2(0, 150)))).is_false()


## 무사 둘이 겹쳐 서면 걸으며 벌어진다.
func test_heavies_part() -> void:
	var a := _foe("waegun_heavy", Vector2(-5, -200))
	var b := _foe("waegun_heavy", Vector2(5, -200))
	for i in 300:
		_now += 1.0 / 60.0
		for e: Enemy in [a, b]:
			e.global_position += CommanderFormation.part(e, Vector2.ZERO, _hero, 150.0) / 60.0
	assert_float(((a.global_position - b.global_position) / CommanderFormation.gap_of(a, b)).length()).is_greater(0.9)


## 무사 내려치기 둘: 같은 자리면 앞 것이 칠 즈음까지, 칠 때도 벌어지게.
func test_second_heavy_waits_for_the_first() -> void:
	for mode in 3:
		var a := _foe("waegun_heavy", Vector2(-120, 0), mode)
		var b := _foe("waegun_heavy", Vector2(120, 0), mode)
		_tell(a, 0.9)
		assert_bool(TellTurn.holds(b)).override_failure_message("mode %d" % mode).is_true()
		a.attack._timer = 0.05
		_now += 0.05
		assert_bool(TellTurn.holds(b)).is_false()
		a.attack.cancel()
		a.free()
		b.free()
		CommanderMoves.reset()


## 문을 물어 풀릴 때까지 걸린 초 (3초 넘으면 -1).
func _until_open(gate: Callable) -> float:
	for i in 180:
		if not gate.call():
			return i / 60.0
		_now += 1.0 / 60.0
	return -1.0


## 큰 몸은 졸병 도형이 떨어지기를 짧게만 기다린다 (많아야 big_over_wait), 졸병은 큰 몸을 기다린다.
func test_big_goes_before_grunts() -> void:
	var g := _foe("waegun_soldier", Vector2(80, 0))
	var h := _foe("waegun_heavy", Vector2(-120, 0))
	_tell(g, 30.0)
	assert_float(_until_open(TellTurn.holds.bind(h))).is_equal_approx(TellTurn.data().at(TellTurn.data().big_over_wait, h.difficulty_mode), 0.05)
	g.attack._timer = 0.05
	_now += 1.0
	assert_bool(TellTurn.holds(h)).is_false()
	g.attack.cancel()
	_tell(h, 0.9)
	_now += 1.0
	assert_bool(TellTurn.holds(g)).is_true()
	h.attack.cancel()


## 대장은 중장 도형 위에 새 예고를 얹지 않게 짧게만 미룬다: 곧 칠 것·졸병 것·안 겹치는 것은 기다리지 않는다.
func test_boss_lets_a_heavy_finish_first() -> void:
	var d := TellTurn.data()
	for mode in 3:
		var b := _foe("waegun_commander", Vector2(0, -120), mode)
		var h := _foe("waegun_heavy", Vector2(-120, 0), mode)
		_tell(h, 30.0)
		assert_bool(b.attack.is_shoot()).is_false()
		assert_bool(bool(b.attack.big_defer.call())).override_failure_message("mode %d" % mode).is_true()
		_now += 1.0
		assert_float(_until_open(TellTurn.boss_waits.bind(b))).is_equal_approx(d.boss_wait, 0.05)
		assert_bool(TellTurn.boss_waits(b)).is_false()  # 같은 때 다른 기술로 또 물어도 처음부터 다시 기다리지 않는다
		_now += 1.0
		h.attack._timer = d.boss_left * 0.5
		assert_bool(TellTurn.boss_waits(b)).is_false()
		h.attack.cancel()
		var g := _foe("waegun_soldier", Vector2(80, 0), mode)
		_tell(g, 30.0)
		assert_bool(TellTurn.boss_waits(b)).is_false()
		g.attack.cancel()
		for e: Enemy in [b, h, g]:
			e.free()
		CommanderMoves.reset()


## 지옥의 앞세운 기술: 기다리다 버려지기 (DrawnMoveDue.HOLD_MAX) 전에 풀어 준다.
func test_boss_lets_a_drawn_move_out_in_time() -> void:
	var b := _foe("waegun_commander", Vector2(0, -120), 2)
	var h := _foe("waegun_heavy", Vector2(-120, 0), 2)
	_tell(h, 30.0)
	b.attack.set_meta(DrawnMoveDue.HOLD, [b.attack.age, EnemyAttackData.new(), b.attack.data])
	assert_bool(TellTurn.boss_waits(b)).is_true()
	b.attack.age += DrawnMoveDue.HOLD_MAX - 0.1
	assert_bool(TellTurn.boss_waits(b)).is_false()
	h.attack.cancel()


## 내닫기 끝 내려치기 (0.3초 안에만 침)는 졸병 도형을 기다리지 않는다: 기다리면 어려움·지옥에서 늘 때를 놓친다.
func test_dash_end_does_not_wait_for_grunt_shapes() -> void:
	for mode in 3:
		var g := _foe("waegun_soldier", Vector2(80, 0), mode)
		var h := _foe("waegun_heavy", Vector2(-120, 0), mode)
		_tell(g, 30.0)
		assert_bool(TellTurn.holds(h)).is_true()
		ShotTurns.landing = h
		assert_bool(TellTurn.holds(h) or TellTurn.holds(h)).is_false()
		ShotTurns.landing = null
		g.attack.cancel()
		g.free()
		h.free()
		CommanderMoves.reset()
		_now += 1.0


## 협공 (이 문을 지나지 않고 뜬 졸병 예고 — 대형 일제·북·함성 돌격) 동안 저 혼자 치는 졸병은 쉰다. 협공 자신은 묻지 않는다.
func test_lone_grunts_rest_during_a_joint_attack() -> void:
	var a := _foe("waegun_soldier", Vector2(80, 0))
	var b := _foe("waegun_soldier", Vector2(0, 400))
	_tell(a, 0.8, false)
	assert_bool(TellTurn.together(a)).is_true()
	assert_bool(TellTurn.holds(b)).is_true()
	a.attack._timer = 0.05
	_now += 0.05
	assert_bool(TellTurn.holds(b)).is_false()  # 협공이 막 떨어질 때면 그 뒤에 칠 것은 예고해도 된다
	a.attack._timer = 0.8
	_now += 0.05
	TellTurn.joining = true
	assert_bool(TellTurn.holds(b)).is_false()
	TellTurn.joining = false
	a.attack.cancel()


## 아무도 영영 기다리지 않는다: 오래 기다렸으면 한순간 겹침만 피하고 나간다.
func test_long_wait_lets_go() -> void:
	var a := _foe("waegun_soldier", Vector2(80, 0))
	var b := _foe("waegun_soldier", Vector2(-80, 0))
	_tell(a, 30.0)
	var out := -1.0
	for i in 300:
		_now += 1.0 / 60.0
		if not TellTurn.holds(b):
			out = i / 60.0
			break
	var most := TellTurn.data().at(TellTurn.data().grunt_wait, 0)
	assert_float(out).is_between(most - 0.1, most + 0.1)
	a.attack.cancel()


## 기다리는 동안 멀뚱히 서 있지 않고 옆으로 돈다. 멀리서 달려오는 걸음은 그대로.
func test_waiting_steps_sideways() -> void:
	var a := _foe("waegun_soldier", Vector2(80, 0))
	var b := _foe("waegun_soldier", Vector2(-80, 0))
	_tell(a, 1.0)
	assert_vector(TellTurn.step(b, Vector2.ZERO)).is_equal(Vector2.ZERO)
	TellTurn.holds(b)
	var v := TellTurn.step(b, Vector2.ZERO)
	assert_float(absf(v.y)).is_greater(10.0)
	assert_float(absf(v.x)).is_less(0.01)
	a.attack.cancel()


## 껐을 때 (시뮬 짝 '전'): 큰 몸도 차례도 없던 그대로.
func test_off_is_the_old_way() -> void:
	var d := TellTurn.data().duplicate() as TellTurnData
	d.on = false
	TellTurn.override = d
	var a := _foe("waegun_heavy", Vector2(-120, 0))
	var b := _foe("waegun_heavy", Vector2(120, 0))
	_tell(a, 0.9)
	assert_bool(TellTurn.holds(b)).is_false()
	assert_bool(CommanderSpacing.is_big(b)).is_false()
	a.attack.cancel()


## 한 무리에 큰 몸 하나.
func test_one_big_per_squad() -> void:
	var s := GruntSquads.Squad.new()
	var m := GruntSquads.Man.new()
	m.big = true
	GruntSquads._men[901] = m
	s.ids.append(901)
	var n := GruntSquads.Man.new()
	assert_bool(GruntSquads._takes(s, n)).is_true()
	n.big = true
	assert_bool(GruntSquads._takes(s, n)).is_false()
	GruntSquads._men.erase(901)


## 노량 조총·대마도 궁수 줄: 왼쪽 → 오른쪽 셋으로 (자리 순서 = 옆 순서).
func test_lines_fire_left_to_right() -> void:
	for f: String in ["noryang_gunner_line", "noryang_gunner_line_w1", "tsushima_archer_line", "tsushima_archer_line_w1"]:
		var d := load("res://data/formations/%s.tres" % f) as FormationData
		var o := FormationLayout.offsets(d, d.count, Vector2.DOWN)
		assert_int(FormationLayout.group_of(d, d.count - 1)).is_equal(2)
		for i in range(1, d.count):
			assert_int(FormationLayout.group_of(d, i)).is_greater_equal(FormationLayout.group_of(d, i - 1))
			assert_float((o[i].x - o[i - 1].x) * (o[1].x - o[0].x)).is_greater(0.0)


## 낭인 발도: 제 돌진·피한 자리 다시 치기 바로 뒤에는 쉰다 (값은 공격 자료). 다른 공격은 안 미룬다.
func test_ronin_iai_rests_after_its_own_rush() -> void:
	var e := _foe("tsushima_ronin", Vector2(0, -150), 2)
	var iai: EnemyAttackData = null
	for a: EnemyAttackData in e.data.patterns:
		if a.rest_after_rush > 0.0:
			iai = a
	assert_object(iai).is_not_null()
	var rush := EnemyAttackData.new()
	rush.kind = EnemyAttackData.Kind.CHARGE
	e.attack.data = rush
	CommanderBeat.on_result(e, EnemyAttack.Result.HIT)
	assert_bool(CommanderTurn.own_rest(e)).is_false()
	e.attack.data = iai
	assert_bool(CommanderSpacing.holds(e)).is_true()
	_now += iai.rest_after_rush + 0.01
	assert_bool(CommanderTurn.own_rest(e)).is_false()
	var again := EnemyAttackData.new()
	again.set_meta(CommanderKit.READ, true)
	e.attack.data = again
	CommanderBeat.on_result(e, EnemyAttack.Result.HIT)
	e.attack.data = iai
	assert_bool(CommanderTurn.own_rest(e)).is_true()


## 떠돌이 일제 사격 졸병은 이 차례를 묻지 않고 (창이 0.25초뿐), 떠 있어도 다른 졸병을 쉬게 하지 않는다.
func test_loose_volley_gunner_keeps_its_own_beat() -> void:
	var a := _foe("noryang_gunner", Vector2(80, 0))
	var b := _foe("noryang_gunner", Vector2(-80, 0))
	assert_bool(a.attack.data.volley).is_true()
	assert_bool(a.attack.begin_windup(a.global_position, _hero)).is_true()
	assert_bool(TellTurn.holds(b)).is_false()
	assert_bool(TellTurn.together(a)).is_false()
	a.attack.cancel()


## 문을 지나 바로 뜬 예고만 홀로 친 것: 지났지만 못 뜬 뒤 다른 길 (북)로 뜨면 협공.
func test_passed_gate_counts_only_when_it_starts_then() -> void:
	var a := _foe("waegun_soldier", Vector2(80, 0))
	var b := _foe("waegun_soldier", Vector2(-80, 0))
	for x: Array in [[a, 0.0, false], [b, 1.0, true]]:
		assert_bool(TellTurn.holds(x[0])).is_false()
		_now += x[1]
		_tell(x[0], 0.8, false)
		CommanderBeat.on_windup(x[0])
		assert_bool(TellTurn.together(x[0])).is_equal(x[2])
		(x[0] as Enemy).attack.cancel()


## 실제 길: 시작 문 (EnemySetup hush_hold)과 걸음 끝 (CommanderMoves.tick)에 이어져 있다.
func test_wired_into_gate_and_walk() -> void:
	var a := _foe("waegun_heavy", Vector2(-20, -150))
	var b := _foe("waegun_heavy", Vector2(20, -150))
	_tell(a, 0.9)
	assert_bool(bool(b.attack.hush_hold.call())).is_true()
	assert_float(CommanderMoves.tick(b, Vector2.ZERO).x).is_greater(1.0)
	a.attack.cancel()


## 적장끼리: 지옥도 앞 예고가 많이 남았고 같은 자리면 포개지 않는다.
func test_chiefs_do_not_stack_in_hell() -> void:
	var a := _foe("waegun_elite", Vector2(-100, 0), 2)
	var b := _foe("jurchen_elite", Vector2(100, 0), 2)
	_tell(a, 0.9)
	assert_bool(CommanderTurn.stacks(b, _hero, a, false)).is_true()
	a.attack._timer = 0.2
	assert_bool(CommanderTurn.stacks(b, _hero, a, false)).is_false()
	a.attack.cancel()


## 줄이 영웅 위에 서든 아래에 서든 화면 왼쪽 토막이 먼저 쏜다.
func test_line_always_starts_on_the_left() -> void:
	var d := load("res://data/formations/noryang_gunner_line.tres") as FormationData
	for facing: Vector2 in [Vector2.DOWN, Vector2.UP]:
		var o := FormationLayout.offsets(d, d.count, facing)
		var able: Array = []
		for i in d.count:
			var e := _foe("noryang_gunner", o[i])
			e.formation_slot = i
			able.append(e)
		var now := FormationVolley.new().split(d, able)
		assert_int(now.size()).is_between(1, 4)
		var right := -INF
		for e: Enemy in now:
			right = maxf(right, e.global_position.x)
		for e: Enemy in able:
			if not now.has(e):
				assert_float(e.global_position.x).is_greater(right)
			e.free()
