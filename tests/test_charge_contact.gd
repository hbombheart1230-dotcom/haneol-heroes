extends GdUnitTestSuite
## 졸병 돌진은 몸이 닿을 때 맞는다 (ChargeRun), 밀린 적의 빈 자리에서는 안 난다 (TellDrift) — 12-28 사용자 "왜 맞는지 모르게 맞는".

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const GRUNT := preload("res://data/enemies/fg_soldier.tres")
const SPEAR := preload("res://data/enemies/waegun_soldier.tres")
const DT := 1.0 / 60.0

var hero: Player
var sp: EnemySpawner


func before_test() -> void:
	hero = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	hero.add_child(h)
	add_child(hero)
	hero.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = hero
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0


## at에 선 영웅에게 kind 공격의 예고를 막 다 채운 적 (다음 틱에 끝난다).
func _ready_to_strike(d: EnemyData, kind: int, at: Vector2) -> Enemy:
	hero.global_position = at
	var e: Enemy = sp.spawn_at(d, Vector2.ZERO)
	e.set_physics_process(false)
	e.global_position = Vector2.ZERO
	var a := e.attack
	var list: Array = a.patterns if not a.patterns.is_empty() else [a.data]
	a.data = list.filter(func(x: EnemyAttackData) -> bool: return x.kind == kind)[0]
	a.shot_gate = Callable()
	a.hold_left = 0.0
	assert_bool(a.begin_windup(Vector2.ZERO, hero)).is_true()
	a._timer = DT * 0.5
	return e


func _hp() -> int:
	return hero.health.current


## 서 있으면: 예고가 끝난 틱에는 안 맞고, 몸 앞머리가 닿는 틱에 맞는다. 그때 몸은 닿을 만큼 가깝다.
func test_standing_hero_is_hit_when_the_body_arrives() -> void:
	var e := _ready_to_strike(GRUNT, EnemyAttackData.Kind.CHARGE, Vector2(0, 260))
	var full := _hp()
	e._physics_process(DT)
	assert_object(e.charge_run).is_not_null()
	assert_int(_hp()).is_equal(full)
	var n := 0
	while e.charge_run and n < 60:
		var run := e.charge_run
		e._physics_process(DT)
		n += 1
		if _hp() < full:
			var body := run.from.lerp(run.base, run.elapsed / run.time)
			assert_float(body.distance_to(hero.global_position)).is_less_equal(e.body_radius * e.size_mult + hero.body_radius + 1.0)
			assert_float(body.distance_to(hero.global_position)).is_greater(0.0)
	assert_int(_hp()).is_equal(full - e.attack.data.damage)
	assert_bool(e.attack.last_hit).is_true()
	assert_int(n).is_between(3, 14)  # 260px를 달려오는 틀 수
	assert_int(e.attack.strikes).is_equal(1)


## 화면에서도 몸이 온다: 맞은 때 실제 자리가 영웅 곁 (트윈까지 진짜 틀로).
func test_real_body_is_next_to_the_hero_when_it_hits() -> void:
	var e := _ready_to_strike(GRUNT, EnemyAttackData.Kind.CHARGE, Vector2(0, 260))
	var full := _hp()
	e.set_physics_process(true)
	for i in 90:
		await get_tree().physics_frame
		if _hp() < full:
			break
	assert_int(_hp()).is_less(full)
	assert_float(e.global_position.distance_to(hero.global_position)).is_less(130.0)


## 닿기 전에 걸어서 옆으로 나가면 안 맞는다.
func test_stepping_out_before_contact_is_a_miss() -> void:
	var e := _ready_to_strike(GRUNT, EnemyAttackData.Kind.CHARGE, Vector2(0, 260))
	var full := _hp()
	e._physics_process(DT)
	hero.global_position = Vector2(70, 260)
	for i in 60:
		e._physics_process(DT)
	assert_int(_hp()).is_equal(full)
	assert_object(e.charge_run).is_null()
	assert_bool(e.attack.last_hit).is_false()


## 달리다 죽으면 그 자리에서 멈춘다: 돌진 트윈이 쓰러지는 몸을 끌고 가지 않는다.
func test_a_runner_killed_mid_charge_stops_there() -> void:
	var e := _ready_to_strike(GRUNT, EnemyAttackData.Kind.CHARGE, Vector2(0, 260))
	e._physics_process(DT)
	assert_bool(e.is_charging()).is_true()
	e.health.kill()
	assert_bool(e.health.is_dead()).is_true()
	assert_bool(e.is_charging()).is_false()


## 닿기 전에 내닫기로 나가면 피한 것 (회피 보상도).
func test_dashing_out_before_contact_is_an_evade() -> void:
	var e := _ready_to_strike(GRUNT, EnemyAttackData.Kind.CHARGE, Vector2(0, 260))
	var full := _hp()
	var got := [0]
	hero.evaded.connect(func(_a: Variant = null, _b: Variant = null) -> void: got[0] += 1)
	e._physics_process(DT)
	hero.request_dash(Vector2.RIGHT)
	hero.global_position = Vector2(90, 260)
	for i in 60:
		e._physics_process(DT)
	assert_int(_hp()).is_equal(full)
	assert_int(got[0]).is_equal(1)


## 띠 안에서 내닫던 중에 몸이 닿아도 피한 것이고, 후속 읽기가 그 적을 안다.
func test_dashing_through_the_body_counts_for_the_landing_read() -> void:
	var e := _ready_to_strike(GRUNT, EnemyAttackData.Kind.CHARGE, Vector2(0, 200))
	var full := _hp()
	var seen := [0, false]
	hero.evaded.connect(func() -> void:
		seen[0] += 1
		seen[1] = ChargeRun.just_evaded(e, hero.dash_start_position()))
	e._physics_process(DT)
	hero.request_dash(Vector2.UP)
	for i in 30:
		e._physics_process(DT)
	assert_int(_hp()).is_equal(full)
	assert_int(seen[0]).is_equal(1)
	assert_bool(seen[1]).is_true()


## 몸이 지나간 뒤 띠에 들어와도 안 맞는다.
func test_entering_behind_the_body_is_safe() -> void:
	var e := _ready_to_strike(GRUNT, EnemyAttackData.Kind.CHARGE, Vector2(200, 60))
	var a := e.attack
	a.aim_dir = Vector2.DOWN
	a._was_inside = false
	var full := _hp()
	e._physics_process(DT)
	while e.charge_run and e.charge_run.elapsed < e.charge_run.time * 0.8:
		e._physics_process(DT)
	hero.global_position = Vector2(0, 20)
	for i in 60:
		e._physics_process(DT)
	assert_int(_hp()).is_equal(full)


## 달리다 맞아 멈춘 몸은 거기서 끝: 멀리 선 영웅은 안 맞는다.
func test_a_stopped_body_does_not_hit() -> void:
	var e := _ready_to_strike(GRUNT, EnemyAttackData.Kind.CHARGE, Vector2(0, 300))
	var full := _hp()
	e._physics_process(DT)
	e._physics_process(DT)
	e._stop_charge()
	for i in 60:
		e._physics_process(DT)
	assert_int(_hp()).is_equal(full)
	assert_object(e.charge_run).is_null()


## 대장 돌진은 이번에 그대로 (예고 끝에 친다).
func test_bosses_keep_the_old_way() -> void:
	var b: Enemy = sp.spawn_at(load("res://data/enemies/noryang_shimazu.tres"), Vector2.ZERO)
	b.set_physics_process(false)
	assert_bool(b.attack.has_meta(ChargeRun.ON)).is_false()


## 예고 중 크게 밀린 창병: 옛 자리에서 안 난다 (밀린 만큼 예고가 몸을 따라감). 작은 움찔에는 안 움직인다.
func test_a_pushed_spear_takes_its_tell_along() -> void:
	for push: float in [30.0, 160.0]:
		var e := _ready_to_strike(SPEAR, EnemyAttackData.Kind.THRUST, Vector2(0, 120))
		var a := e.attack
		var full := _hp()
		var was := a.aim_origin
		e.global_position = Vector2(0, -push)
		TellDrift.note(e, Vector2(0, -push))
		assert_float(a.aim_origin.distance_to(was)).is_equal_approx(maxf(push - Enemy.AI.tell_drift_px, 0.0), 0.5)
		assert_bool(a.contains(hero.global_position)).is_equal(push < 40.0)
		e._physics_process(DT)
		if push > 40.0:
			assert_int(_hp()).is_equal(full)
		e.free()


## 진짜 넉백으로도: 예고 중 밀린 몸과 예고 자리가 tell_drift_px 넘게 벌어지지 않는다.
func test_knockback_never_leaves_the_tell_behind() -> void:
	var e := _ready_to_strike(SPEAR, EnemyAttackData.Kind.THRUST, Vector2(0, 120))
	var a := e.attack
	a._timer = 0.6
	a.walkup_px = 0.0
	e.knockback = Vector2(0, -1400)
	e.set_physics_process(true)
	for i in 20:
		await get_tree().physics_frame
	assert_int(a.state).is_equal(EnemyAttack.State.WINDUP)
	assert_float(e.global_position.length()).is_greater(60.0)
	assert_float(e.global_position.distance_to(a.aim_origin)).is_less_equal(Enemy.AI.tell_drift_px + 2.0)


## 사람에 막혀 덜 걸은 것은 밀린 것이 아니다. 뒤로·옆으로 간 몫만 센다.
func test_blocked_steps_are_not_pushes() -> void:
	assert_vector(TellDrift.pushed(Vector2.ZERO, Vector2(5, 0))).is_equal(Vector2.ZERO)
	assert_vector(TellDrift.pushed(Vector2(3, 0), Vector2(5, 0))).is_equal_approx(Vector2.ZERO, Vector2.ONE * 0.01)
	assert_vector(TellDrift.pushed(Vector2(-4, 0), Vector2(5, 0))).is_equal_approx(Vector2(-4, 0), Vector2.ONE * 0.01)


## 예고가 거의 끝났을 때 영웅 발밑으로 밀려도 옮겨 오지 않는다.
func test_a_late_push_does_not_drop_the_tell_on_the_hero() -> void:
	var e := _ready_to_strike(SPEAR, EnemyAttackData.Kind.THRUST, Vector2(0, 120))
	var a := e.attack
	hero.global_position = Vector2(150, 60)
	var was := a.aim_origin
	TellDrift.note(e, Vector2(190, 0))
	assert_vector(a.aim_origin).is_equal(was)
	assert_bool(a.contains(hero.global_position)).is_false()


## 달리다 죽거나 기절하면 띠가 곧바로 걷힌다.
func test_the_band_goes_when_the_runner_is_stopped() -> void:
	for how: String in ["kill", "stun"]:
		var e := _ready_to_strike(GRUNT, EnemyAttackData.Kind.CHARGE, Vector2(0, 300))
		e._physics_process(DT)
		assert_bool(EnemyArt.telling(e)).is_true()
		if how == "kill":
			e.health.damage(99999)
		else:
			e.stun(1.0)
		assert_bool(EnemyArt.telling(e)).is_false()
		e.free()


## 협공의 몰이 돌진: 달리는 동안은 아직 친 것이 아니다 (제 공격으로 바꾸지 않는다). 끝나면 친 것.
func test_a_pair_waits_for_the_running_body() -> void:
	var e := _ready_to_strike(GRUNT, EnemyAttackData.Kind.CHARGE, Vector2(0, 260))
	var pair: FoePairs = auto_free(FoePairs.new())
	pair._strikes = e.attack.strikes
	e._physics_process(DT)
	assert_object(e.charge_run).is_not_null()
	assert_bool(pair._struck(e)).is_false()
	for i in 60:
		e._physics_process(DT)
	assert_bool(pair._struck(e)).is_true()


## 달리는 사이 공격 자료가 바뀌면 다른 꼴로 치지 않는다.
func test_a_swapped_attack_never_lands_as_another_shape() -> void:
	var e := _ready_to_strike(GRUNT, EnemyAttackData.Kind.CHARGE, Vector2(0, 260))
	var full := _hp()
	e._physics_process(DT)
	var other := EnemyAttackData.new()
	other.radius = 900.0
	e.attack.data = other
	e._physics_process(DT)
	assert_int(_hp()).is_equal(full)
	assert_object(e.charge_run).is_null()


## 달리는 동안 띠는 땅에 박혀 있다 (몸을 따라가지 않는다). 끝나면 적의 자식으로 돌아온다.
func test_the_band_stays_on_the_ground_while_the_body_runs() -> void:
	var e := _ready_to_strike(GRUNT, EnemyAttackData.Kind.CHARGE, Vector2(0, 260))
	var rim := e.get_node(^"TelegraphRim") as TelegraphRim
	e._physics_process(DT)
	rim._process(DT)
	e.global_position = Vector2(0, 100)
	assert_bool(EnemyArt.fill_on_top(e)).is_true()
	assert_vector(rim.global_position).is_equal(Vector2.ZERO)
	assert_vector(rim.fill_top.to_local(e.attack.aim_origin)).is_equal(e.attack.aim_origin)
	for i in 60:
		e._physics_process(DT)
	rim._process(DT)
	assert_bool(rim.top_level).is_false()
	assert_vector(rim.position).is_equal(Vector2.ZERO)
