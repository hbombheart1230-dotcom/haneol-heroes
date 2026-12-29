extends GdUnitTestSuite
## 갈다합 '숨죽이기' (12-22 사용자): 손을 떼고 가만히 1.5초. 자동 공격은 그동안 쉬고, 밀려난 것은 어긴 것이 아니다.

var p: Player


func before_test() -> void:
	p = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.set_physics_process(false)


func test_only_the_hand_breaks_it() -> void:
	assert_bool(PilsalStillAnswer.acting(p)).is_false()
	p.set_move_input(Vector2.RIGHT)
	assert_bool(PilsalStillAnswer.acting(p)).is_true()
	p.set_move_input(Vector2.ZERO)
	p.hinder.throw(Vector2.UP, 200.0, 0.3, 0.0, 0.1)  # 밀림: 어긴 것이 아니다
	p.compute_velocity(1.0 / 60.0)
	p.apply_recoil(Vector2(30, 0))
	assert_bool(PilsalStillAnswer.acting(p)).is_false()
	p.hinder.reset()
	p.request_dash(Vector2.UP)
	assert_bool(PilsalStillAnswer.acting(p)).is_true()


func test_moving_starts_over() -> void:
	var calm := 0.0
	for i in 60:
		calm = PilsalStillAnswer.settle(calm, 1.0 / 60.0, false)
	assert_float(calm).is_equal_approx(1.0, 0.01)
	assert_float(PilsalStillAnswer.settle(calm, 1.0 / 60.0, true)).is_equal(0.0)


## 손을 뗀 동안 자동 평타가 안 나간다, 풀리면 다시 나간다.
func test_auto_attack_rests_while_hushed() -> void:
	var a: AutoAttack = auto_free(AutoAttack.new())
	a.player = p
	a.data = p.hero.attack
	add_child(a)
	a.set_physics_process(false)
	var foe: Node2D = auto_free(Node2D.new())
	add_child(foe)
	foe.global_position = p.global_position + Vector2(80, 0)
	var swings: Array[int] = []
	a.melee_windup.connect(func(_d: Vector2) -> void: swings.append(1))
	p.hinder.hush(1.0)
	for i in 30:
		a.tick(1.0 / 60.0, [foe])
	assert_int(swings.size()).is_equal(0)
	p.hinder.reset()
	for i in 5:
		a.tick(1.0 / 60.0, [foe])
	assert_int(swings.size()).is_greater(0)


## 창은 조용할 때만 열린다: 졸병이 예고 중이면 기다리고, 그동안 새 공격은 미룬다 (메인 12-23).
func test_window_waits_for_threats_to_pass() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = p
	add_child(sp)
	sp.set_physics_process(false)
	var boss := sp.spawn_at(load("res://data/enemies/jurchen_chieftain.tres"), Vector2(0, -200))
	var grunt := sp.spawn_at(load("res://data/enemies/jurchen_soldier.tres"), Vector2(60, 0))
	for e: Enemy in [boss, grunt]:
		e.set_physics_process(false)
	assert_bool(PilsalQuiet.wanted(boss)).is_true()
	grunt.attack.state = EnemyAttack.State.WINDUP
	assert_bool(PilsalQuiet.ready_to_open(boss)).is_false()
	grunt.attack.state = EnemyAttack.State.READY
	assert_bool(PilsalQuiet.ready_to_open(boss)).is_true()
	assert_float(grunt.attack.hold_left).is_greater(0.0)
	assert_bool(PilsalQuiet.quiet(grunt)).is_true()
	assert_int(ContactRule.damage(grunt)).is_equal(0)
	assert_bool(BossHush.holds(grunt)).is_true()  # 대형 일제 공격도 이 문을 본다
	boss.set_meta(BossBigBeat.COUNT, BossPilsalAnswer.data_of(boss).big_count)  # 큰 것을 다 쓴 뒤 — 다음은 작은 필살: 가만히 있는 창이 없으니 기다리지도 세우지도 않는다
	assert_bool(PilsalQuiet.wanted(boss)).is_false()
	assert_bool(PilsalQuiet.quiet(boss)).is_false()
	assert_bool(PilsalQuiet.asking(get_tree())).is_true()


func test_other_bosses_do_not_wait() -> void:
	var e := auto_free(load("res://scenes/enemy.tscn").instantiate()) as Enemy
	e.data = load("res://data/enemies/yodong_murongxi.tres")
	add_child(e)
	assert_bool(PilsalQuiet.ready_to_open(e)).is_true()
	assert_bool(e.has_meta(PilsalQuiet.ASK)).is_false()


func test_galdahap_uses_stillness_not_the_bar() -> void:
	var f := load("res://data/combat/frame_gyeongbok.tres") as BossFrameData
	assert_float(f.check_time).is_equal(0.0)
	assert_bool(f.pilsal_must_hit).is_true()
	var d := f.pilsal_answer
	assert_int(d.kind).is_equal(PilsalAnswerData.Kind.STILL)
	assert_float(d.time - 0.6 - d.still_sec).is_greater_equal(1.0)  # 읽고 나서 한 번은 어겨도 다시 할 틈
	assert_float(d.still_from).is_less_equal(0.6)
	assert_float(d.time - d.still_sec - d.still_from).is_greater(0.9)


## 12-23 고함에 무너지는 눈: 고함 셋이 1.5초 안에, 갈수록. 다 채우면 눈이 떨어진 뒤에야 풀린다.
func test_three_shouts_then_the_snow_falls() -> void:
	var d := (load("res://data/combat/frame_gyeongbok.tres") as BossFrameData).pilsal_answer
	assert_int(d.still_shouts.size()).is_equal(3)
	assert_float(d.still_shouts[2]).is_less(d.still_sec)
	assert_object(d.still_snow).is_not_null()
	assert_int(PilsalStillAnswer.shouts_by(0.0, d.still_shouts)).is_equal(0)
	assert_int(PilsalStillAnswer.shouts_by(0.9, d.still_shouts)).is_equal(2)
	assert_int(PilsalStillAnswer.shouts_by(d.still_sec, d.still_shouts)).is_equal(3)
	var now := [50.0]
	EnemyAttack.clock = func() -> float: return now[0]
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = p
	add_child(sp)
	sp.set_physics_process(false)
	var e := sp.spawn_at(load("res://data/enemies/jurchen_chieftain.tres"), Vector2(0, -200))
	e.set_physics_process(false)
	p.dash = DashCharges.new(2, 1.0)
	PilsalStillAnswer.start(e, d)
	var a := PilsalStillAnswer.of(e)
	var t := 0.0
	BigBeatCueView.stagger(e, d.hint, 9.0, d.hint_px, 0.2)
	while not a.settled() and t < 5.0:
		now[0] += 1.0 / 60.0
		t += 1.0 / 60.0
		a.tick(e)
	assert_float(t).is_equal_approx(d.still_from + d.still_sec, 0.1)  # 셈은 그대로
	assert_object(BigBeatCueView.of(e)).is_null()  # 다 참으면 할 일 글이 걷힌다 (12-28)
	assert_int(a.shouts).is_equal(3)
	assert_bool(a.done()).is_false()
	assert_float(float(e.get_meta(BossPilsalAnswer.UNTIL)) - now[0]).is_greater(d.still_fall)  # 떨어지기 전에 창이 안 닫힌다
	p.set_move_input(Vector2.RIGHT)  # 떨어지는 동안은 움직여도 된다
	now[0] += d.still_fall + 0.01
	a.tick(e)
	assert_bool(a.done()).is_true()
	PilsalStillAnswer.clear(e)
	EnemyAttack.clock = Callable()
