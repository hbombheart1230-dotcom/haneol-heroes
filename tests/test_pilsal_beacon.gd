extends GdUnitTestSuite
## 오시와케 '봉화' (12-23): 불화살이 가까울 때 봉화 쪽으로 내달아야 풀린다. 대장 쪽 내닫기·되받아치기로는 안 풀린다.

const DATA := "res://data/combat/pilsal_answer/oshiwake_fire_arrow.tres"


func _d() -> PilsalAnswerData:
	return load(DATA) as PilsalAnswerData


func test_only_dashing_at_the_beacon_counts() -> void:
	var hero := Vector2.ZERO
	var beacon := Vector2(300, 0)
	var boss := Vector2(0, -200)
	assert_bool(PilsalBeaconAnswer.toward(hero, Vector2.RIGHT, beacon, 30.0, boss, 46.0)).is_true()
	assert_bool(PilsalBeaconAnswer.toward(hero, Vector2.RIGHT.rotated(deg_to_rad(28.0)), beacon, 30.0, boss, 46.0)).is_true()
	assert_bool(PilsalBeaconAnswer.toward(hero, Vector2.UP, beacon, 30.0, boss, 46.0)).is_false()  # 대장 쪽
	assert_bool(PilsalBeaconAnswer.toward(hero, Vector2.RIGHT, beacon, 30.0, Vector2(150, 0), 46.0)).is_false()  # 대장이 사이에: 대장 쪽 내닫기와 같음


func _boss_with_hero() -> Array:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/gwanggaeto.tres")
	add_child(p)
	p.set_physics_process(false)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = p
	add_child(sp)
	sp.set_physics_process(false)
	var e := sp.spawn_at(load("res://data/enemies/silla_relief_chief.tres"), Vector2(0, -260))
	e.set_physics_process(false)
	return [p, sp, e]


func _arrow(sp: Node, p: Player, at: Vector2) -> EnemyArrow:
	var a := EnemyArrow.new()
	a.setup(p, at, _d().shot)
	a.set_meta(BossPilsalAnswer.SHOT, true)
	sp.add_child(a)
	a.set_physics_process(false)
	a.global_position = at
	return a


func test_dash_pulls_the_arrow_to_the_beacon() -> void:
	var r := _boss_with_hero()
	var p: Player = r[0]
	var e: Enemy = r[2]
	PilsalBeaconAnswer.start(e, _d())
	var a := PilsalBeaconAnswer.of(e)
	assert_bool(a.spot.is_finite()).is_true()
	assert_float(a.spot.distance_to(e.global_position)).is_greater_equal(_d().min_boss_px - 1.0)
	a.tick(e)
	p.request_dash((a.spot - p.global_position).normalized())
	a.tick(e)
	assert_bool(a.caught()).is_false()  # 불화살이 없으면 아무 일도 없다
	p._dash_time_left = 0.0
	p._since_dash_start = 5.0
	a.tick(e)
	var shot := _arrow(r[1], p, Vector2(0, -150))
	e.set_meta(BossPilsalAnswer.UNTIL, EnemyAttack.now_sec() + 0.05)
	p.dash = DashCharges.new(2, 1.0)
	assert_bool(p.request_dash((a.spot - p.global_position).normalized())).is_true()
	a.tick(e)
	assert_bool(a.caught()).is_true()
	assert_float(a.lit_at).is_less(a.caught_at + 1.0)
	shot.global_position = p.global_position  # 같은 틀에 화살 제 충돌이 돌아도 보통 되받기는 안 나간다
	shot.step(1.0 / 60.0)
	assert_bool(shot.evaded).is_false()
	assert_float(float(e.get_meta(BossPilsalAnswer.UNTIL))).is_greater(a.lit_at)  # 창 끝에 끌어도 불이 붙는다
	assert_float(e.attack.hold_left).is_greater(a.lit_at - EnemyAttack.now_sec())  # 그동안 대장도 새 공격을 안 건다
	PilsalBeaconAnswer.clear(e)


func test_dash_at_the_boss_does_nothing() -> void:
	var r := _boss_with_hero()
	var p: Player = r[0]
	var e: Enemy = r[2]
	PilsalBeaconAnswer.start(e, _d())
	var a := PilsalBeaconAnswer.of(e)
	p._since_dash_start = 5.0
	a.tick(e)
	_arrow(r[1], p, Vector2(0, -120))
	p.request_dash(Vector2.UP)
	a.tick(e)
	assert_bool(a.caught()).is_false()
	e.set_meta(BossPilsalAnswer.UNTIL, EnemyAttack.now_sec() + 5.0)
	BossPilsalAnswer.reflected(e)  # 되받은 화살이 대장을 맞혀도 답이 아니다
	assert_bool(e.has_meta(BossPilsalAnswer.REFLECTED)).is_false()
	PilsalBeaconAnswer.clear(e)


func test_oshiwake_frame_uses_the_beacon() -> void:
	var f := load("res://data/combat/frame_silla.tres") as BossFrameData
	assert_int(f.pilsal_answer.kind).is_equal(PilsalAnswerData.Kind.BEACON)
	var d := _d()
	assert_object(d.beacon_art).is_not_null()
	# 셋째 화살도 창 안에 영웅에게 닿는다 (400px 날아옴)
	assert_float(d.shot_first + d.shot_every * (d.count - 1) + 400.0 / d.shot.projectile_speed).is_less(d.time)


## 답 창 동안 휘청해도 푸는 법 글은 남는다 ('휘청!'이 같은 자리에서 지우던 것, 12-23). 창 밖이면 '휘청!'.
func test_stagger_word_keeps_the_hint() -> void:
	var e: Enemy = _boss_with_hero()[2]
	e.set_meta(BossPilsalAnswer.UNTIL, EnemyAttack.now_sec() + 5.0)
	BigBeatCueView.stagger(e, _d().hint, 5.0, 60, 0.2)
	BreakSlump.opened(e, 0.8, false)
	assert_str(BigBeatCueView.of(e).stagger_word).is_equal(_d().hint)
	e.remove_meta(BossPilsalAnswer.UNTIL)
	BreakSlump.opened(e, 0.8, false)
	assert_str(BigBeatCueView.of(e).stagger_word).is_equal(BreakSlump.DATA.plain_word)
	BigBeatCueView.dismiss(e)


## 타격 멈춤이 시작되는 틀에도 글 시간은 한 틀만큼만 준다.
func test_text_time_survives_hit_stop() -> void:
	assert_float(BigBeatCueView.real_step(1.0 / 60.0, 1.0)).is_equal_approx(1.0 / 60.0, 0.0001)
	assert_float(BigBeatCueView.real_step(0.05 / 60.0, 0.05)).is_equal_approx(1.0 / 60.0, 0.0001)
	assert_float(BigBeatCueView.real_step(1.0 / 60.0, 0.05)).is_less_equal(0.05)


## 멈춤이 길게 이어져도 (배율 1·0.3·0.05·0.0005·0) 1초 글은 2초 남짓 안에 사라진다.
func test_text_always_goes_away() -> void:
	for scale: float in [1.0, 0.3, 0.05, 0.0005, 0.0]:
		var left := 1.0
		var frames := 0
		while left > 0.0 and frames < 600:
			left -= BigBeatCueView.real_step(scale / 60.0, scale)
			frames += 1
		assert_int(frames).override_failure_message("배율 %s: %d틀" % [scale, frames]).is_less(130)
