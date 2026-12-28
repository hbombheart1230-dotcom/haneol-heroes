extends GdUnitTestSuite
## 예고를 바뀐 틀만 다시 그린다 (끊김 12-29): 졸병 몸은 예고 동안 쉬고 채움 층(TellFloor)만, 테는 본 값이 바뀐 틀만.
## 바뀌었는데 안 그리면 낡은 예고가 남으므로 그쪽을 더 본다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
var _n := {}


func before_test() -> void:
	EnemyAttack.active_windups = 0


func after_test() -> void:
	EnemyAttack.active_windups = 0  # 상태를 손으로 바꾸니 예고 자리 셈이 다음 시험에 새지 않게


func _player(at := Vector2.ZERO) -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = preload("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.global_position = at
	return p


func _foe(id: String, at: Vector2, p: Player) -> Enemy:
	var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
	e.data = load("res://data/enemies/%s.tres" % id)
	e.position = at
	e.target = p
	add_child(e)
	e.set_physics_process(false)
	e.attack.state = EnemyAttack.State.READY
	assert_bool(EnemyAttackPhase.begin(e.attack, e.global_position, p)).is_true()
	e.attack.target_point = at + Vector2(0, 40)  # 과녁도 영웅에게서 멀리 (채움이 바닥 층)
	var rim := e.get_node(^"TelegraphRim") as TelegraphRim
	rim.set_process(false)
	for row: Array in [["몸", e], ["테", rim], ["위", rim.fill_top], ["층", e.tell_floor]]:
		if row[1]:
			(row[1] as CanvasItem).draw.connect(_count.bind(row[0]))
	return e


func _count(k: String) -> void:
	_n[k] = int(_n.get(k, 0)) + 1


## 한 틱: 적의 다시 그리기 부름 → 테의 처리 → 그리기.
func _step(e: Enemy) -> Dictionary:
	_n = {}
	TellFirst.forget()
	TelegraphOverlap.forget()
	TellFloor.touch(e)
	(e.get_node(^"TelegraphRim") as TelegraphRim)._process(0.016)
	await get_tree().process_frame
	await get_tree().process_frame
	return _n


func _settled(e: Enemy) -> void:
	for i in 3:
		await _step(e)


func test_steady_tell_redraws_only_the_fill() -> void:
	var p := _player()
	var e := _foe("waegun_soldier", Vector2(0, -900), p)
	await _settled(e)
	for i in 3:
		assert_dict(await _step(e)).is_equal({"층": 1})


func test_rim_follows_every_value_it_shows() -> void:
	var p := _player()
	var e := _foe("waegun_soldier", Vector2(0, -900), p)
	await _settled(e)
	var a := e.attack
	var changes := {
		"방향": func() -> void: a.aim_dir = a.aim_dir.rotated(0.2),
		"시작 자리": func() -> void: a.aim_origin += Vector2(3, 0),
		"과녁": func() -> void: a.target_point += Vector2(0, 5),
		"밀린 몸": func() -> void: e.global_position += Vector2(2, 0),
		"다른 공격": func() -> void: a.data = a.data.duplicate(),
		"치기 직전": func() -> void: a._timer = 0.01,
	}
	for k: String in changes:
		(changes[k] as Callable).call()
		assert_int((await _step(e)).get("테", 0)).override_failure_message("%s가 바뀌어도 테를 안 그림" % k).is_equal(1)
		assert_int((await _step(e)).get("테", 0)).is_equal(0)


func test_fill_moves_between_floor_and_top() -> void:
	var p := _player()
	var e := _foe("waegun_soldier", Vector2(0, -900), p)
	await _settled(e)
	p.global_position = e.global_position + Vector2(0, 60)
	var n := await _step(e)
	assert_int(n.get("층", 0)).is_equal(1)  # 바닥 것을 지움
	assert_int(n.get("위", 0)).is_equal(1)
	n = await _step(e)
	assert_int(n.get("층", 0)).is_equal(0)
	assert_int(n.get("위", 0)).is_equal(1)
	p.global_position = Vector2.ZERO
	n = await _step(e)
	assert_int(n.get("층", 0)).is_equal(1)
	assert_int(n.get("위", 0)).is_equal(1)  # 위 것을 지움
	# 적이 틱을 돈 뒤에 영웅이 멀어진 틀도 (late)
	p.global_position = e.global_position + Vector2(0, 60)
	await _settled(e)
	TellFloor.touch(e)
	p.global_position = Vector2.ZERO
	_n = {}
	(e.get_node(^"TelegraphRim") as TelegraphRim)._process(0.016)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(_n.get("층", 0)).is_equal(1)


func test_end_of_tell_clears_all() -> void:
	var p := _player()
	var e := _foe("waegun_soldier", Vector2(0, -900), p)
	await _settled(e)
	e.attack.state = EnemyAttack.State.READY
	var n := await _step(e)
	assert_int(n.get("층", 0)).is_equal(1)
	assert_int(n.get("테", 0)).is_equal(1)
	assert_dict(await _step(e)).is_empty()


func test_body_redraws_when_its_own_picture_changes() -> void:
	var p := _player()
	var e := _foe("waegun_soldier", Vector2(0, -900), p)
	await _settled(e)
	e.size_mult *= 1.2
	assert_int((await _step(e)).get("몸", 0)).is_equal(1)
	e.set_meta(RisingRockFx.RAISED, 20.0)
	assert_int((await _step(e)).get("몸", 0)).is_equal(1)
	assert_int((await _step(e)).get("몸", 0)).is_equal(0)
	e._stun_left = 0.5
	for i in 2:
		assert_int((await _step(e)).get("몸", 0)).is_equal(1)  # 기절 고리는 늘 돈다
	e._stun_left = 0.0
	assert_int((await _step(e)).get("몸", 0)).is_equal(1)  # 고리를 지운다
	assert_int((await _step(e)).get("몸", 0)).is_equal(0)


## 이름표·막대가 있는 적과 대장은 예전 길: 층이 쉬고 몸이 매 틱 채움까지.
func test_named_foes_keep_the_old_way() -> void:
	var p := _player()
	var e := _foe("waegun_soldier", Vector2(0, -900), p)
	await _settled(e)
	e.affix = EliteAffixData.new()
	for i in 2:
		assert_int((await _step(e)).get("몸", 0)).is_equal(1)
	assert_bool(TellFloor.holds(e)).is_false()
	e.affix = null
	await _step(e)
	assert_bool(TellFloor.holds(e)).is_true()
	var d := (load("res://data/enemies/waegun_soldier.tres") as EnemyData).duplicate() as EnemyData
	d.is_elite = true
	var big: Enemy = auto_free(ENEMY_SCENE.instantiate())
	big.data = d
	big.target = p
	add_child(big)
	assert_object(big.tell_floor).is_null()


## 영웅이 밟아 '곧 맞을 것'이 되면 굵은 테로 (TellFirst.near), 몸 크기가 바뀌면 재질의 몸 자리도 (TellOwnBody).
func test_first_to_hit_and_own_body_follow() -> void:
	var p := _player()
	var e := _foe("waegun_soldier", Vector2(0, -900), p)
	await _settled(e)
	assert_int(TellFirst.near(e)).is_equal(0)
	p.global_position = e.attack.aim_origin + e.attack.aim_dir * 40.0
	if e.attack.data.kind == EnemyAttackData.Kind.SLAM:
		p.global_position = e.attack.target_point
	assert_int((await _step(e)).get("테", 0)).is_equal(1)
	assert_int(TellFirst.near(e)).is_greater(0)
	assert_int((await _step(e)).get("테", 0)).is_equal(0)
	var m := (e.get_node(^"TelegraphRim") as TelegraphRim).material as ShaderMaterial
	assert_vector(m.get_shader_parameter(&"hero")).is_equal(p.global_position)
	e.size_mult *= 1.3
	await _step(e)
	assert_vector(m.get_shader_parameter(&"body_r")).is_equal(TellOwnBody.body(e).size)


## 진짜 틱으로: 예고 동안 적이 스스로 채움 층만 부르고 몸은 쉰다 (enemy.gd의 부름).
func test_real_ticks_leave_the_body_alone() -> void:
	var p := _player()
	var e := _foe("waegun_soldier", Vector2(0, -900), p)
	e.attack._timer = 5.0
	e.attack._windup_total = 5.0
	await _settled(e)
	e.set_physics_process(true)
	for i in 3:
		await get_tree().physics_frame
	_n = {}
	for i in 8:
		await get_tree().physics_frame
	assert_int(e.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_int(_n.get("층", 0)).is_greater(3)
	assert_int(_n.get("몸", 0)).is_equal(0)


## 빈틈이 끝난 틀에 소용돌이를 지운다: 남으면 '지금 치면 더 아프다'는 틀린 신호 (12-29). 졸병은 층만, 정예는 몸을 한 번.
func test_opening_swirl_goes_when_the_opening_ends() -> void:
	for elite: bool in [false, true]:
		var p := _player()
		var e := _foe("waegun_soldier", Vector2(0, -900), p)
		if elite:
			e.affix = EliteAffixData.new()
		var a := e.attack
		a.state = EnemyAttack.State.RECOVER
		a._timer = 0.05
		await _settled(e)
		e.set_physics_process(true)
		while a.state == EnemyAttack.State.RECOVER:
			_n = {}
			await get_tree().physics_frame
		a.hold(5.0)  # 곧바로 새 예고를 하지 않게
		await get_tree().physics_frame
		await get_tree().process_frame
		assert_int(_n.get("몸" if elite else "층", 0)).is_greater(0)
		if not elite:
			assert_bool(e.tell_floor.painted).is_false()
		_n = {}
		for i in 4:
			await get_tree().physics_frame
		assert_dict(_n).is_empty()  # 한 번만
		e.set_physics_process(false)


## 같은 공격을 곧바로 다시: 앞 예고와 값이 모두 같아도 새 예고의 테·채움을 그린다. 예고가 취소돼도 지운다.
func test_same_attack_again_and_cancel() -> void:
	var p := _player()
	var e := _foe("waegun_soldier", Vector2(0, -900), p)
	await _settled(e)
	e.attack.cancel()
	var n := await _step(e)
	assert_int(n.get("테", 0)).is_equal(1)
	assert_int(n.get("층", 0)).is_equal(1)
	e.attack.state = EnemyAttack.State.WINDUP
	n = await _step(e)
	assert_int(n.get("테", 0)).is_equal(1)
	assert_int(n.get("층", 0)).is_equal(1)


## 얼어 있는 동안 시작된 예고가 다시 그리기 없이 사라져도 다음 틱에 지운다 (검토 12-29).
func test_fill_left_by_a_frozen_foe_is_cleared() -> void:
	var p := _player()
	var e := _foe("waegun_soldier", Vector2(0, -900), p)
	await _settled(e)
	assert_bool(e.tell_floor.painted).is_true()
	e.attack.state = EnemyAttack.State.READY
	e.attack.hold(5.0)
	e._tell_shown = false
	_n = {}
	e.set_physics_process(true)
	for i in 3:
		await get_tree().physics_frame
	await get_tree().process_frame
	assert_int(_n.get("층", 0)).is_equal(1)
	assert_bool(e.tell_floor.painted).is_false()
