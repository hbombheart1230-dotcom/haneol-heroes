extends GdUnitTestSuite
## 곧 맞을 예고 (TellFirst, 12-28): 영웅이 안에 든 것 가운데 먼저 칠 하나는 굵게, 마지막 0.25초는 가장 세게, 나머지 졸병은 옅게(사라지지 않게).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")


var _width := TelegraphStyleData.default().first_width


func before_test() -> void:
	TellFirst.forget()


func after_test() -> void:
	TelegraphStyleData.default().first_width = _width
	TellFirst.forget()


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = preload("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	return p


## left초 뒤에 치는 예고를 띄운 적. aim = 원이 떨어질 자리.
func _foe(p: Player, id: String, aim: Vector2, left: float) -> Enemy:
	var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
	e.data = load("res://data/enemies/%s.tres" % id)
	e.position = aim + Vector2(90, 0)
	e.target = p
	add_child(e)
	e.set_physics_process(false)
	e.attack.state = EnemyAttack.State.READY
	assert_bool(EnemyAttackPhase.begin(e.attack, e.global_position, p)).is_true()
	e.attack.target_point = aim
	e.attack._timer = left
	TellFirst.forget()
	return e


func test_first_to_strike_is_clear_and_hands_over() -> void:
	var s := TelegraphStyleData.default()
	var p := _player()
	var later := _foe(p, "chaser", Vector2(10, 0), 0.5)
	var first := _foe(p, "chaser", Vector2(-10, 0), 0.4)
	var far := _foe(p, "chaser", Vector2(200, 0), 0.3)
	assert_bool(TellFirst.is_first(first)).is_true()
	assert_int(TellFirst.near(first)).is_equal(1)
	assert_float(TellFirst.alpha(first)).is_equal(1.0)
	assert_int(TellFirst.near(later)).is_equal(0)
	assert_float(TellFirst.alpha(later)).is_equal(s.first_later)
	assert_float(TellFirst.alpha(far)).is_equal(s.first_outside)  # 안 닿을 것은 먼저 쳐도 옅게
	assert_float(s.first_outside).is_between(0.4, s.first_later)  # 뛰어들면 맞으니 사라지지 않게
	first.attack.state = EnemyAttack.State.RECOVER  # 쳤다: 다음 것이 이어받는다
	TellFirst.forget()
	assert_int(TellFirst.near(later)).is_equal(1)
	assert_float(TellFirst.alpha(later)).is_equal(1.0)


## 마지막 0.25초: 먼저 칠 하나만 가장 세게, 같은 틀에 치면 둘 다. 뒤이어 칠 것은 굵지 않아도 옅지 않다.
func test_last_quarter_second_is_strongest_only_where_it_hits() -> void:
	var p := _player()
	var a := _foe(p, "chaser", Vector2(0, 0), 0.1)
	var b := _foe(p, "chaser", Vector2(5, 0), 0.2)
	var far := _foe(p, "chaser", Vector2(200, 0), 0.1)
	assert_int(TellFirst.near(a)).is_equal(2)
	assert_int(TellFirst.near(b)).is_equal(0)
	assert_float(TellFirst.alpha(b)).is_equal(1.0)
	assert_int(TellFirst.near(far)).is_equal(0)
	assert_float(TellFirst.alpha(far)).is_equal(1.0)  # 밖이어도 곧 떨어지면 또렷이 (걸어 들어가면 맞는다)
	b.attack._timer = 0.1
	TellFirst.forget()
	assert_int(TellFirst.near(a)).is_equal(2)
	assert_int(TellFirst.near(b)).is_equal(2)


func test_outside_everything_and_big_foes_stay_as_before() -> void:
	var p := _player()
	var far := _foe(p, "chaser", Vector2(200, 0), 0.4)
	assert_float(TellFirst.alpha(far)).is_equal(1.0)
	_foe(p, "chaser", Vector2(0, 0), 0.4)
	var big := _foe(p, "waegun_heavy", Vector2(200, 5), 0.6)
	assert_bool(TelegraphOverlap.is_grunt(big)).is_false()
	assert_float(TellFirst.fill(big)).is_equal(Enemy.ai_data().tell_near_fill_alpha)
	assert_float(TellFirst.alpha(big)).is_equal(1.0)


## 화면의 테·위 채움이 그 진하기로: 새 예고는 바로, 그 뒤엔 스며서. 끄면 예전 그대로.
func test_rim_follows_and_switch_restores() -> void:
	var s := TelegraphStyleData.default()
	var p := _player()
	var a := _foe(p, "chaser", Vector2(10, 0), 0.5)
	var b := _foe(p, "chaser", Vector2(-10, 0), 0.4)
	var ra := a.get_node(^"TelegraphRim") as TelegraphRim
	var rb := b.get_node(^"TelegraphRim") as TelegraphRim
	ra._process(0.016)
	rb._process(0.016)
	assert_float(ra.modulate.a).is_equal_approx(s.first_later, 0.001)
	assert_float(rb.modulate.a).is_equal(1.0)
	assert_float(rb.fill_top.modulate.a).is_equal_approx(s.first_fill, 0.001)
	b.attack.state = EnemyAttack.State.RECOVER
	TellFirst.forget()
	for i in 200:
		ra._process(0.016)
	assert_float(ra.modulate.a).is_equal(1.0)
	s.first_width = 1.0  # 숫자 하나로 끔
	TellFirst.forget()
	assert_float(TellFirst.alpha(a)).is_equal(1.0)
	assert_int(TellFirst.near(a)).is_equal(0)


## 굵어지는 쪽은 맞는 자리 쪽으로만: 원·부채·띠의 바깥 가장자리는 그대로, 고리의 안 테는 안전한 안쪽으로 안 들어온다.
func test_thicker_rim_only_grows_into_the_hit_area() -> void:
	var s := TelegraphStyleData.default()
	for shape: Array in [[TelegraphPaint.Rim.CIRCLE, 80.0, 0.0], [TelegraphPaint.Rim.CONE, 150.0, 0.8], [TelegraphPaint.Rim.BAND, 260.0, 30.0]]:
		var pts := TelegraphPaint._rim_pts(shape[0], shape[1], shape[2], s)
		var was := _reach(pts, s, 0, false)
		for n in [1, 2]:
			var now := _reach(pts, s, n, false)
			assert_float(now.y).is_less_equal(was.y + 0.6)
			assert_float(now.x).is_greater(was.x + 1.0)
	var ring := TelegraphPaint._rim_pts(TelegraphPaint.Rim.CIRCLE, 90.0, 0.0, s)
	var before := _reach(ring, s, 0, true)
	for n in [1, 2]:
		var now := _reach(ring, s, n, true)
		assert_float(now.y).is_greater(before.y + 1.0)


## 먹 획 띠가 경계에서 [안쪽, 바깥쪽]으로 나간 가장 먼 거리.
func _reach(pts: PackedVector2Array, s: TelegraphStyleData, n: int, hole: bool, flash := false) -> Vector2:
	TelegraphPaint.near = n
	var bp: PackedVector2Array = TelegraphPaint._brush(pts, s, flash, false, 1.0, false, false, 0, hole)[1]
	TelegraphPaint.near = 0
	var out := Vector2.ZERO
	for q in bp:
		var d := INF
		for i in pts.size() - 1:
			d = minf(d, q.distance_to(Geometry2D.get_closest_point_to_segment(q, pts[i], pts[i + 1])))
		if Geometry2D.is_point_in_polygon(q, pts):
			out.x = maxf(out.x, d)
		else:
			out.y = maxf(out.y, d)
	return out


## 세기가 다른 테가 묶음 열쇠에서 섞이지 않는다.
func test_rim_cache_keeps_strengths_apart() -> void:
	var s := TelegraphStyleData.default()
	var c: Node2D = auto_free(Node2D.new())
	add_child(c)
	TelegraphPaint.clear_cache()
	c.draw.connect(func() -> void:
		for n in 3:
			TelegraphPaint.near = n
			TelegraphPaint._rim(c, TelegraphPaint.Rim.CIRCLE, 80.0, s.circle_squash, Vector2.ZERO, 0.0, s, false, 1.0)
		TelegraphPaint.near = 0)
	c.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(TelegraphPaint._cache.size()).is_equal(3)


## 치기 직전 획(flash)에서도 예전보다 가늘어지지 않는다 (좁은 창 띠 포함).
func test_never_thinner_than_before_at_the_strike() -> void:
	var s := TelegraphStyleData.default()
	for half: float in [25.0, 45.0]:
		var pts := TelegraphPaint._rim_pts(TelegraphPaint.Rim.BAND, 170.0, half, s)
		var was := _reach(pts, s, 0, false, true)
		var now := _reach(pts, s, 2, false, true)
		assert_float(now.x).is_greater(was.x)
		assert_float(now.y).is_equal_approx(was.y, 0.6)


## 달려오는 돌진: 닿을 때까지 먼저 칠 것이고, 지나가면 다음 것에 넘긴다. 이미 피한 예고는 먼저 칠 것이 아니다.
func test_running_charge_stays_first_and_evaded_does_not() -> void:
	var p := _player()
	var other := _foe(p, "chaser", Vector2(5, 0), 0.4)
	var run := _foe(p, "chaser", Vector2(0, 0), 0.5)
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CHARGE
	d.length = 300.0
	d.width = 90.0
	d.damage = 10
	run.global_position = Vector2(150, 0)
	run.attack.data = d
	run.attack.aim_origin = run.global_position
	run.attack.aim_dir = Vector2.LEFT
	run.attack.state = EnemyAttack.State.RECOVER
	run.charge_run = ChargeRun.new()
	run._charge_tw = run.create_tween()
	run._charge_tw.tween_interval(5.0)
	assert_bool(ChargeRun.running(run)).is_true()
	TellFirst.forget()
	assert_int(TellFirst.near(run)).is_equal(2)
	assert_float(TellFirst.alpha(run)).is_equal(1.0)
	assert_int(TellFirst.near(other)).is_equal(0)
	run.global_position = Vector2(-140, 0)  # 지나갔다
	TellFirst.forget()
	assert_int(TellFirst.near(run)).is_equal(0)
	assert_int(TellFirst.near(other)).is_greater(0)
	other.attack._evaded = true
	TellFirst.forget()
	assert_int(TellFirst.near(other)).is_equal(0)
