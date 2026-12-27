extends GdUnitTestSuite
## 근접 잡몹 똑똑하게 (feel/melee-ai): ㉮ 공격권 돌려주기, ㉯ 앞질러 조준, ㉰ 둘러싸기. 모두 EnemyAIData 값으로 켜고 끔.

func before_test() -> void:
	AttackTokens.clear()


func after_test() -> void:
	AttackTokens.clear()
	EnemyAttack.active_windups = 0  # begin_windup이 센 전역 예고 슬롯을 비운다


func _ai(token: int = -1, lead: int = -1, flank: int = -1) -> EnemyAIData:
	var ai := EnemyAIData.new()
	ai.max_melee_tokens = 1
	ai.token_return_level = token
	ai.lead_aim_level = lead
	ai.flank_level = flank
	return ai


func test_resting_holder_returns_token_so_next_melee_gets_in() -> void:
	var ai := _ai(0)
	var a := EnemyBrain.new(ai, null, 1, true)
	var b := EnemyBrain.new(ai, null, 2, true)
	a.steer(Vector2.RIGHT, 200.0)
	assert_bool(AttackTokens.has(1)).is_true()
	a.ready_in = 1.8  # 방금 쳐서 한참 쉰다
	b.ready_in = 0.0
	a.steer(Vector2.RIGHT, 200.0)
	assert_bool(AttackTokens.has(1)).is_false()
	b.steer(Vector2.RIGHT, 200.0)
	assert_bool(AttackTokens.has(2)).is_true()  # 칠 수 있는 쪽이 든다


func test_token_return_off_or_below_level_keeps_old_behaviour() -> void:
	for ai in [_ai(-1), _ai(1)]:  # 끔 / 어려움부터인데 지금 보통
		AttackTokens.clear()
		var a := EnemyBrain.new(ai, null, 1, true)
		var b := EnemyBrain.new(ai, null, 2, true)
		a.steer(Vector2.RIGHT, 200.0)
		a.ready_in = 1.8
		a.steer(Vector2.RIGHT, 200.0)
		assert_bool(AttackTokens.has(1)).is_true()  # 예전처럼 쥐고 있음
		b.steer(Vector2.RIGHT, 200.0)
		assert_bool(AttackTokens.has(2)).is_false()


func test_lead_aim_puts_the_strike_ahead_of_a_moving_hero() -> void:
	var p: Player = auto_free(Player.new())
	add_child(p)
	p.global_position = Vector2(100, 0)
	p.velocity = Vector2(0, 250)
	var data := EnemyAttackData.new()
	data.kind = EnemyAttackData.Kind.THRUST
	data.windup = 0.6
	var plain := EnemyAttack.new(data)
	plain.begin_windup(Vector2.ZERO, p)
	assert_vector(plain.target_point).is_equal(p.global_position)
	var lead := EnemyAttack.new(data)
	lead.lead_k = 0.6
	lead.lead_max = 150.0
	lead.begin_windup(Vector2.ZERO, p)
	assert_vector(lead.target_point).is_equal(Vector2(100, 90.0))  # 250 × 0.6 × 0.6
	assert_float(lead.aim_dir.y).is_greater(plain.aim_dir.y)  # 가던 쪽으로 기움
	lead.lead_max = 40.0
	var capped := EnemyAttack.new(data)
	capped.lead_k = 0.6
	capped.lead_max = 40.0
	capped.begin_windup(Vector2.ZERO, p)
	assert_float(capped.target_point.distance_to(p.global_position)).is_equal_approx(40.0, 0.001)
	var still := EnemyAttack.new(data)
	still.lead_k = 0.6
	still.lead_max = 150.0
	p.velocity = Vector2.ZERO
	still.begin_windup(Vector2.ZERO, p)
	assert_vector(still.target_point).is_equal(p.global_position)  # 가만히 서면 전과 같다


func test_lead_aim_skips_shooters() -> void:
	var p: Player = auto_free(Player.new())
	add_child(p)
	p.velocity = Vector2(0, 250)
	var data := EnemyAttackData.new()
	data.kind = EnemyAttackData.Kind.SHOOT
	var a := EnemyAttack.new(data)
	a.lead_k = 0.6
	a.lead_max = 150.0
	a.begin_windup(Vector2(200, 0), p)
	assert_vector(a.target_point).is_equal(p.global_position)


func test_flankers_go_round_to_the_side_the_hero_is_heading() -> void:
	var ai := _ai(-1, -1, 1)
	ai.max_melee_tokens = 0  # 아무도 공격권이 없다: 고리 위 둘레 돌기
	for hv in [Vector2(0, 200), Vector2(0, -200)]:
		var ys := []
		for id in [1, 2]:  # 홀짝이 달라도 영웅이 가는 쪽으로 같이 돈다
			var b := EnemyBrain.new(ai, null, id, true)
			b.level = 1
			b.hero_vel = hv
			ys.append(signf(b.steer(Vector2.RIGHT, ai.hold_radius).y))
		assert_float(ys[0]).is_equal(ys[1])
	var a := EnemyBrain.new(ai, null, 1, true)
	var c := EnemyBrain.new(ai, null, 2, true)
	a.hero_vel = Vector2(0, 200)
	c.hero_vel = Vector2(0, 200)
	assert_float(signf(a.steer(Vector2.RIGHT, ai.hold_radius).y)).is_not_equal(signf(c.steer(Vector2.RIGHT, ai.hold_radius).y))  # 보통(level 0)은 예전처럼 홀짝


func test_default_data_turns_on_token_lead_and_flank_at_normal() -> void:  # 둘러싸기 보통부터 (12-09 생기 초안)
	var ai: EnemyAIData = load("res://data/enemies/enemy_ai.tres")
	assert_bool(EnemyAIData.on(ai.token_return_level, 0)).is_true()
	assert_bool(EnemyAIData.on(ai.lead_aim_level, 0)).is_true()
	assert_bool(EnemyAIData.on(ai.flank_level, 0)).is_true()


func _enemy(path: String, level: int) -> Enemy:
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.data = load(path)
	e.difficulty_level = level
	add_child(auto_free(e))
	e.set_physics_process(false)
	return e


func test_lead_aim_reaches_enemy_only_for_plain_melee_at_the_right_level() -> void:
	var soldier := _enemy("res://data/enemies/waegun_soldier.tres", 0)
	EnemyMeleeContext.apply(soldier)
	assert_float(soldier.attack.lead_k).is_greater(0.0)  # 보통부터 켜짐
	var archer := _enemy("res://data/enemies/jurchen_archer.tres", 0)
	EnemyMeleeContext.apply(archer)
	assert_float(archer.attack.lead_k).is_equal(0.0)  # 원거리는 영향 없음
	var elite := _enemy("res://data/enemies/elite_warrior.tres", 2)
	EnemyMeleeContext.apply(elite)
	assert_float(elite.attack.lead_k).is_equal(0.0)  # 정예는 영향 없음
	var ring := _enemy("res://data/enemies/waegun_soldier.tres", 0)
	ring.formation = FormationBrain.new(FormationData.new(), null, Vector2.ZERO, Vector2.RIGHT)
	EnemyMeleeContext.apply(ring)
	assert_float(ring.attack.lead_k).is_equal(0.0)  # 대형 구성원은 줄을 지킨다
	for heavy in ["res://data/enemies/waegun_heavy.tres", "res://data/enemies/cc_beetle.tres", "res://data/enemies/heavy.tres"]:
		var h := _enemy(heavy, 0)
		EnemyMeleeContext.apply(h)
		assert_float(h.attack.lead_k).is_equal(0.0)  # 중장·무거운 적은 앞질러 조준 안 함


func test_resting_enemy_returning_token_is_released_once_and_can_retake() -> void:
	var ai := _ai(0)
	var a := EnemyBrain.new(ai, null, 1, true)
	a.steer(Vector2.RIGHT, 200.0)
	a.ready_in = 2.0
	a.steer(Vector2.RIGHT, 200.0)
	a.steer(Vector2.RIGHT, 200.0)  # 이미 놓았다: 두 번 놓아도 무사
	assert_int(AttackTokens.count()).is_equal(0)
	a.ready_in = 0.1
	a.steer(Vector2.RIGHT, 200.0)
	assert_bool(AttackTokens.has(1)).is_true()  # 다시 칠 때가 되면 도로 든다
	a.forget()
	assert_int(AttackTokens.count()).is_equal(0)


func _thrust() -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.THRUST
	d.trigger_range = 170.0
	d.windup = 0.6
	d.length = 170.0
	d.width = 50.0
	return d


func test_lead_aim_min_windup_skips_short_telegraphs() -> void:
	var p: Player = auto_free(Player.new())
	add_child(p)
	p.velocity = Vector2(0, 250)
	var data := _thrust()  # 예고 0.6초
	var a := EnemyAttack.new(data)
	a.lead_k = 0.6
	a.lead_max = 150.0
	a.lead_min_windup = 0.8  # 0.8초 이상에만
	a.begin_windup(Vector2.ZERO, p)
	assert_vector(a.target_point).is_equal(p.global_position)  # 0.6초 예고는 제외
	var b := EnemyAttack.new(data)
	b.lead_k = 0.6
	b.lead_max = 150.0
	b.lead_min_windup = 0.0  # 기본: 0.6초도
	b.begin_windup(Vector2.ZERO, p)
	assert_float(b.target_point.y).is_greater(p.global_position.y)


func test_default_data_has_flank_side_min_and_lead_min_windup_values() -> void:
	var ai: EnemyAIData = load("res://data/enemies/enemy_ai.tres")
	assert_float(ai.flank_side_min).is_equal(0.25)
	assert_float(ai.lead_aim_min_windup).is_equal(0.0)
	assert_int(ai.lead_aim_max_hp).is_equal(60)


func test_enemy_passes_level_cooldown_and_hero_speed_to_its_brain() -> void:
	var p: Player = auto_free(Player.new())
	add_child(p)
	p.velocity = Vector2(120, 0)
	var e := _enemy("res://data/enemies/waegun_soldier.tres", 1)
	e.target = p
	e.attack._cooldown = 1.5
	EnemyMeleeContext.apply(e)
	assert_int(e.brain.level).is_equal(1)
	assert_float(e.brain.ready_in).is_equal_approx(1.5, 0.001)
	assert_vector(e.brain.hero_vel).is_equal(Vector2(120, 0))  # 이 줄이 빠지면 ㉮㉰가 게임에서 조용히 꺼진다


func test_walkup_starts_windup_beyond_range_and_arrives_with_the_strike() -> void:
	var p: Player = auto_free(Player.new())
	add_child(p)
	p.global_position = Vector2(230, 0)
	var off := EnemyAttack.new(_thrust())  # 끔: 사거리 밖에서는 안 시작
	off.tick(0.016, Vector2.ZERO, p)
	assert_bool(off.is_busy()).is_false()
	var on := EnemyAttack.new(_thrust())
	on.walkup_bonus = 70.0
	on.tick(0.016, Vector2.ZERO, p)
	assert_bool(on.is_busy()).is_true()
	assert_float(on.walkup_px).is_equal_approx(60.0, 0.001)  # 230 - 170
	assert_vector(on.aim_origin).is_equal(Vector2(60, 0))  # 도착할 자리부터 예고
	assert_float(on.windup_left()).is_greater_equal(0.59)  # 예고 길이는 그대로
	assert_bool(on.contains(p.global_position)).is_true()  # 도착하면 맞는 자리
	var far := EnemyAttack.new(_thrust())
	far.walkup_bonus = 70.0
	p.global_position = Vector2(260, 0)
	far.tick(0.016, Vector2.ZERO, p)
	assert_bool(far.is_busy()).is_false()  # 사거리+70보다 멀면 아직


func test_walkup_walks_during_windup_only_for_light_melee() -> void:
	var soldier := _enemy("res://data/enemies/waegun_soldier.tres", 0)
	EnemyMeleeContext.apply(soldier)
	assert_float(soldier.attack.walkup_bonus).is_greater(0.0)
	for other in ["res://data/enemies/jurchen_archer.tres", "res://data/enemies/waegun_heavy.tres", "res://data/enemies/cc_beetle.tres", "res://data/enemies/elite_warrior.tres"]:
		var e := _enemy(other, 0)
		EnemyMeleeContext.apply(e)
		assert_float(e.attack.walkup_bonus).is_equal(0.0)  # 궁수·중장·딱정벌레·정예는 영향 없음
	var ring := _enemy("res://data/enemies/waegun_soldier.tres", 0)
	ring.formation = FormationBrain.new(FormationData.new(), null, Vector2.ZERO, Vector2.RIGHT)
	EnemyMeleeContext.apply(ring)
	assert_float(ring.attack.walkup_bonus).is_equal(0.0)  # 대형 구성원은 줄을 지킨다
	soldier.attack.state = EnemyAttack.State.WINDUP
	soldier.attack.walkup_px = 60.0
	soldier.attack.aim_dir = Vector2.RIGHT
	assert_vector(EnemySteer.busy(soldier)).is_equal_approx(Vector2.RIGHT * 100.0, Vector2(0.01, 0.01))  # 60px ÷ 0.6초 (px/s)


func test_walkup_skips_slam_circles_unless_enabled_and_off_means_off() -> void:
	var p: Player = auto_free(Player.new())
	add_child(p)
	p.global_position = Vector2(230, 0)
	var slam := _thrust()
	slam.kind = EnemyAttackData.Kind.SLAM
	slam.radius = 80.0
	var a := EnemyAttack.new(slam)
	a.walkup_bonus = 70.0  # SLAM은 영웅 자리에 원이라 제외 (walkup_slam 꺼짐)
	a.tick(0.016, Vector2.ZERO, p)
	assert_bool(a.is_busy()).is_false()
	var b := EnemyAttack.new(slam)
	b.walkup_bonus = 70.0
	b.walkup_slam = true
	b.tick(0.016, Vector2.ZERO, p)
	assert_bool(b.is_busy()).is_true()
	assert_bool(EnemyAIData.on(-1, 0)).is_false()  # 끔(-1)은 어느 난이도에서도 꺼짐
	assert_bool(EnemyAIData.on(0, 0)).is_true()
	assert_bool(EnemyAIData.on(1, 0)).is_false()  # 어려움부터는 보통에서 꺼짐
	var none := EnemyAttack.new(slam)  # 접근 거리 0이면 사거리 밖에서 시작하지 않는다
	none.tick(0.016, Vector2.ZERO, p)
	assert_bool(none.is_busy()).is_false()


func test_walkup_creep_stops_when_the_windup_is_interrupted() -> void:
	var soldier := _enemy("res://data/enemies/waegun_soldier.tres", 0)
	soldier.attack.state = EnemyAttack.State.WINDUP
	soldier.attack.walkup_px = 60.0
	soldier.attack.aim_dir = Vector2.RIGHT
	assert_float(EnemySteer.busy(soldier).length()).is_greater(0.0)
	soldier.attack.cancel()  # 맞아서 예고가 끊기면 걸음도 멈춘다
	assert_vector(EnemySteer.busy(soldier)).is_equal(Vector2.ZERO)
