extends PilsalWindowRig
## 광폭에 바꿔 넣는 디버프 셋 (29, BossFrenzySkillData.trade_in): 갈다합 붙잡아 던짐 · 묵포공 꿀 · 시마즈 화약 연기.

const GAL := "res://data/enemies/jurchen_chieftain.tres"
const MUK := "res://data/enemies/mukpodo_squirrel.tres"
const SHI := "res://data/enemies/noryang_shimazu.tres"


func _trade(b: Enemy, mode: int) -> EnemyAttackData:
	b.difficulty_mode = mode
	return BossDebuff.fit_chain(b.data.boss_feel.frenzy_skill.trade_in, mode)


func _step(b: Enemy, n: int = 1) -> void:
	for i in n:
		now += DT
		player.global_position += player.compute_velocity(DT) * DT
		BossDebuff.tick(b)


func _grab(mode: int = 0) -> Enemy:
	var b := _open(load(GAL), false, false)
	player.cc_guard = CcGuard.new()
	b.attack.data = _trade(b, mode)
	b.attack.state = EnemyAttack.State.RECOVER
	player.global_position = b.global_position + Vector2(0, 220)
	assert_bool(BossDebuff.land(b, b.attack.data, player)).is_true()
	return b


## 목록에서 그 자리 하나만 바뀌고, 간판 기술은 그대로 남으며, 광폭 밖의 목록은 안 바뀐다.
func test_only_the_named_move_is_traded() -> void:
	for path: String in [GAL, MUK, SHI]:
		var d := load(path) as EnemyData
		var s := d.boss_feel.frenzy_skill
		var found := 0
		for l: Array in [d.patterns] + d.phases.map(func(p: BossPhaseData) -> Array: return p.patterns):
			var names := l.map(func(x: EnemyAttackData) -> String: return x.move_name)
			var t := BossFrenzySkill.swapped(l, d, 0)
			var traded := t.filter(func(x: EnemyAttackData) -> bool: return x.has_meta(BossFrenzySkill.TRADE))
			assert_int(traded.size()).override_failure_message(path).is_equal(1 if names.has(s.trade_out) else 0)
			found += traded.size()
			assert_bool(t.any(func(x: EnemyAttackData) -> bool: return x.move_name == s.trade_out)).is_false()
			for x: EnemyAttackData in l:
				assert_bool(x.has_meta(BossFrenzySkill.TRADE)).is_false()
		assert_int(found).override_failure_message(path + " 바꿀 기술이 목록에 없음").is_greater(0)
		assert_object(s.attack).is_not_null()


func test_rules_of_the_three() -> void:
	for path: String in [GAL, MUK, SHI]:
		var x := (load(path) as EnemyData).boss_feel.frenzy_skill.trade_in
		assert_float(x.windup).is_greater_equal(0.9)
		assert_float(x.frame_hp_frac).is_between(0.04, 0.08)  # 빠져나오면 8% 안 (메인 12-24)
		assert_float(x.debuff.seconds[0]).is_less_equal(2.8)
		assert_float(x.debuff.hell_follow.windup).is_greater_equal(0.9)
		assert_bool(x.debuff.follow_shown).is_true()
		assert_str(x.debuff.word).is_not_empty()
		assert_object(BossDebuff.fit_chain(x, 0).follow_up).is_null()
		var d := load(path) as EnemyData
		for t: EnemyAttackData in BossFrenzySkill.swapped(d.patterns, d, 2):
			if t.has_meta(BossFrenzySkill.TRADE):
				assert_bool(t.follow_up.has_meta(BossFrenzySkill.TRADE)).is_true()
		assert_object(BossDebuff.fit_chain(x, 2).follow_up).is_same(x.debuff.hell_follow)


func test_grabbed_then_thrown_without_harm() -> void:
	for mode in 3:
		var b := _grab(mode)
		var d := b.attack.data.debuff
		var hp := player.health.current
		_step(b, int(d.grab_time / DT) - 2)
		var g := BossDebuff.of(b) as BossGrab
		assert_bool(g.thrown).is_false()
		assert_float(player.global_position.distance_to(g.hand(b))).is_less(12.0)
		assert_bool(player.is_invulnerable()).is_true()
		var from := player.global_position
		_step(b, 100)
		assert_object(BossDebuff.of(b)).is_null()
		assert_float(player.global_position.distance_to(from)).is_between(d.fling_px[mode] * 0.8, d.fling_px[mode] * 1.15)
		assert_int(player.health.current).is_equal(hp)
		assert_bool(player.hinder.walk_blocked()).is_false()
		assert_float(player.hinder.lift()).is_equal(0.0)
		player._skill_invuln = 0.0
		_drop()


func test_a_dash_breaks_the_grip_and_the_throw() -> void:
	for wait: int in [8, 40]:  # 들려 있을 때 · 날아갈 때
		player.dash.charges = 0
		var b := _grab()
		_step(b, wait)
		assert_bool(player.request_dash(Vector2.DOWN)).is_true()
		_step(b)
		assert_object(BossDebuff.of(b)).is_null()
		assert_int(int(b.get_meta(BossDebuff.BROKEN, 0))).is_equal(1)
		PlayerDash.cut(player)
		player._skill_invuln = 0.0
		_drop()


func test_honey_slows_only_the_walk_and_only_inside() -> void:
	var b := _open(load(MUK), false, false)
	var x := _trade(b, 0)
	var at := Vector2(0, 300)
	var f := SlipField.lay(b, x.debuff, at, Vector2.DOWN, x.radius, x.radius)
	assert_bool(f is HoneyPool).is_true()
	f._t = 2.0
	player.global_position = at
	f._touch(DT)
	assert_bool(f.holds()).is_true()
	player.move_input = Vector2.RIGHT
	for i in 30:
		f._touch(DT)
		player.compute_velocity(DT)
	var slow := player.compute_velocity(DT).length()
	assert_float(slow).is_less(player.move_speed * 0.7)
	assert_bool(f.covers(at + Vector2(x.debuff.pool_px[0] * 0.5 * 1.1 + 10.0, 0))).is_false()
	assert_bool(player.request_dash(Vector2.RIGHT)).is_true()  # 내닫기는 그대로
	player.move_input = Vector2.ZERO
	assert_float((f as HoneyPool).depth(Vector2.ZERO)).is_greater(100.0)
	f.free()


## 꿀의 자리는 몇 번째로 깔리든 시뮬·게임이 같고, 다 마르면 어디서도 안 느려진다.
func test_honey_shape_is_fixed_and_dries_out() -> void:
	var b := _open(load(MUK), false, false)
	var x := _trade(b, 2)
	for n in 3:
		b.set_meta(BossDebuff.SERIAL, n)
		var one := SlipField.lay(b, x.debuff, Vector2.ZERO, Vector2.DOWN, x.radius, x.radius) as HoneyPool
		var two := SlipField.lay(b, x.debuff, Vector2.ZERO, Vector2.DOWN, x.radius, x.radius) as HoneyPool
		one._t = 1.5
		two._t = 1.5
		for i in 12:
			var at := Vector2.from_angle(TAU * i / 12.0) * 180.0
			assert_float(one.depth(at)).is_equal(two.depth(at))
			assert_bool(one.covers(at * 0.3)).is_true()
			assert_bool(one.covers(at * 2.2)).is_false()
		one.left = 0.05
		assert_bool(one.covers(Vector2.ZERO)).is_false()
		one.free()
		two.free()


func test_smoke_pattern_is_made_once_by_a_worker() -> void:
	PowderSmoke.warm()
	var a := PowderSmoke.pattern()
	assert_object(a).is_same(PowderSmoke.pattern())
	assert_vector(Vector2(a.get_size())).is_equal(Vector2(256, 256))
	assert_int(PowderSmoke._job).is_equal(-1)


func test_a_dash_clears_the_smoke_for_a_while() -> void:
	var b := _open(load(SHI), false, false)
	var x := _trade(b, 0)
	var f := SlipField.lay(b, x.debuff, b.global_position, Vector2.DOWN, 1.0, 1.0) as Whiteout
	assert_object(f).is_not_null()
	var tight := f.want_clear()
	player.facing = f.dir  # 등지는 것은 이 연기에는 안 듣는다
	assert_float(f.want_clear()).is_equal(tight)
	assert_bool(player.request_dash(Vector2.DOWN)).is_true()
	assert_float(f.want_clear()).is_greater(tight + 100.0)
	f.free()
