extends PilsalWindowRig
## 방패 우리 (BossCage, 오시와케 광폭 29): 방패는 못 지나가고 틈은 늘 열려 있다, 방패를 깨면 그 자리도 길, 나가면 대장이 비틀.

const OSHI := "res://data/enemies/silla_relief_chief.tres"


func _hit(mode: int = 0) -> BossCage:
	var b := _open(load(OSHI), false, false)
	b.difficulty_mode = mode
	player.cc_guard = CcGuard.new()
	b.attack.data = BossDebuff.fit_chain(b.data.boss_feel.frenzy_skill.attack_for(mode), mode)
	b.attack.state = EnemyAttack.State.RECOVER
	player.global_position = b.global_position + Vector2(0, 300)
	b.attack.target_point = player.global_position
	assert_bool(BossDebuff.land(b, b.attack.data, player)).is_true()
	return BossDebuff.of(b) as BossCage


func _boss() -> Enemy:
	return (player.get_meta(BossDebuff.HELD) as WeakRef).get_ref() as Enemy


## 한 쪽으로 secs초 걷는다. 풀렸으면 true.
func _walk(b: Enemy, way: Vector2, secs: float) -> bool:
	player.move_input = way
	for i in int(secs / DT):
		now += DT
		player.global_position += player.compute_velocity(DT) * DT
		BossDebuff.tick(b)
		if BossDebuff.of(b) == null:
			break
	player.move_input = Vector2.ZERO
	return BossDebuff.of(b) == null


func test_shields_stop_him_and_the_gap_lets_him_out() -> void:
	for mode in 3:
		var c := _hit(mode)
		var b := _boss()
		assert_bool(c.blocked(c.gap)).is_false()
		assert_bool(c.blocked(c.gap + PI)).is_true()
		assert_bool(_walk(b, -c.way_out(), 0.8)).is_false()
		assert_float(player.global_position.distance_to(c.center)).is_less(c.d.cage_px)
		player.global_position = c.center
		c._last = c.center
		assert_bool(_walk(b, c.way_out(), 0.8)).is_true()
		assert_int(int(b.get_meta(BossDebuff.BROKEN, 0))).is_equal(1)
		_drop()


func test_a_dash_does_not_slip_through_a_shield() -> void:
	var c := _hit()
	var b := _boss()
	assert_bool(player.request_dash(-c.way_out())).is_true()
	for i in 20:
		now += DT
		player.global_position += player.compute_velocity(DT) * DT
		BossDebuff.tick(b)
	assert_object(BossDebuff.of(b)).is_not_null()
	assert_float(player.global_position.distance_to(c.center)).is_less(c.d.cage_px)


func test_a_broken_shield_is_a_second_way_out() -> void:
	var c := _hit()
	var b := _boss()
	var i := c.angles.size() / 2
	var way := Vector2.from_angle(c.angles[i])
	for n in int(c.d.shield_hits[0]):
		assert_bool(c.standing(i)).is_true()
		assert_int(c.strike(way)).is_equal(i)
	assert_bool(c.standing(i)).is_false()
	assert_bool(_walk(b, way, 0.8)).is_true()


func test_it_falls_by_itself_and_lets_go_of_the_signals() -> void:
	var c := _hit()
	var b := _boss()
	assert_bool(_walk(b, Vector2.ZERO, c.d.seconds[0] + 0.1)).is_true()
	assert_int(int(b.get_meta(BossDebuff.BROKEN, 0))).is_equal(0)
	assert_bool(BossDebuff.held(player)).is_false()
	var aa := player.get_node_or_null(^"AutoAttack") as AutoAttack
	if aa:
		assert_bool(aa.melee_swung.is_connected(c._on_swung)).is_false()


func test_he_springs_back_so_he_is_never_in_his_own_cage() -> void:
	var b := _open(load(OSHI), false, false)
	b.attack.data = b.data.boss_feel.frenzy_skill.attack
	b.attack.target_point = b.global_position + Vector2(0, 90)
	b.attack.state = EnemyAttack.State.WINDUP
	b.attack._timer = b.attack.data.windup
	b.attack._windup_total = b.attack.data.windup
	for i in int(b.attack.data.windup / DT) - 1:
		b.global_position += BossCage.back_off(b) * DT
		b.attack._timer -= DT
	assert_float(b.global_position.distance_to(b.attack.target_point)).is_greater(b.attack.data.min_range - 12.0)
	b.attack.state = EnemyAttack.State.RECOVER
	assert_vector(BossCage.back_off(b)).is_equal(Vector2.ZERO)


func test_the_hell_thrust_is_always_shown() -> void:
	var c := _hit(2)
	var b := _boss()
	var a := b.attack
	assert_vector(EnemySteer.chase(b, [])).is_equal(Vector2.ZERO)  # 제 우리 안으로 걸어 들지 않는다
	a.last_struck = a.data
	assert_bool(BossDebuff.keeps_tell(a)).is_false()
	a.data = a.data.follow_up
	assert_object(a.data).is_same(c.d.hell_follow)
	assert_bool(BossDebuff.keeps_tell(a)).is_true()


func test_data_keeps_the_rules() -> void:
	var s := (load(OSHI) as EnemyData).boss_feel.frenzy_skill
	var d := s.attack.debuff
	assert_int(d.kind).is_equal(BossDebuffData.Kind.CAGE)
	assert_float(d.seconds[0]).is_less_equal(2.0)
	assert_float(s.attack.windup).is_greater_equal(0.9)
	assert_float(d.hell_follow.windup).is_greater_equal(0.9)
	assert_float(s.attack.radius).is_less(d.cage_px)
	assert_float(s.attack.min_range).is_greater(d.cage_px)  # 대장까지 우리에 들지 않게
	for g in d.gap_deg:  # 틈은 영웅 몸 둘이 지나갈 만큼
		assert_float(2.0 * d.cage_px * sin(deg_to_rad(g) * 0.5)).is_greater(120.0)
	assert_str(d.word).is_not_empty()
