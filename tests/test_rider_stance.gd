extends GdUnitTestSuite
## 기마의 짜임 (37, RiderStance): 서서 노려보다 → 제자리에서 모아 → 확 터지고 → 버티며 멎는다.

const DT := 1.0 / 60.0
const HEAVY := ["fg_rider", "gu_yan_rider", "yodong_rider"]
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

var d: GallopData
var s: RiderStance


func before_test() -> void:
	BossSim.reset_globals()
	GameTime.reset_all()
	d = GallopData.new()
	s = RiderStance.new()
	s.heading = Vector2.RIGHT


func after_test() -> void:
	EnemyAttack.active_windups = 0
	GameTime.reset_all()


func _attack(kind: EnemyAttackData.Kind) -> EnemyAttack:
	var a: EnemyAttack = auto_free(EnemyAttack.new())
	a.data = EnemyAttackData.new()
	a.data.kind = kind
	return a


## 작은 흔들림은 따라가지 않고 서 있는다. 서 있을 초를 다 채워야 떠난다 (겹쳤을 때만 바로 비킨다).
func test_it_stands_still_and_does_not_follow_small_wishes() -> void:
	for i in 30:
		assert_vector(s.step(Vector2(0, 60), Vector2.RIGHT, DT, d, 150.0, false, 1)).is_equal(Vector2.ZERO)
	assert_bool(s.standing).is_true()
	assert_float(s.need).is_between(d.stand_sec.x, d.stand_sec.y)
	assert_vector(s.step(Vector2(150, 0), Vector2.RIGHT, DT, d, 150.0, false, 1)).is_equal(Vector2.ZERO)  # 아직 0.5초
	assert_float(s.step(Vector2(150, 0), Vector2.RIGHT, DT, d, 150.0, true, 1).length()).is_greater(0.0)
	assert_bool(s.standing).is_false()


## 등 뒤를 보려면 휙 돌지 않고 작은 걸음으로 돌아서고, 그동안은 노려본 초로 치지 않는다.
func test_it_steps_around_instead_of_spinning() -> void:
	s.standing = true
	var n := 0
	while n < 200:
		var was := s.heading
		var v := s.step(Vector2.ZERO, Vector2.LEFT, DT, d, 150.0, false, 1)
		if v == Vector2.ZERO:
			break
		assert_float(absf(rad_to_deg(was.angle_to(s.heading)))).is_less_equal(d.step_turn_deg * DT + 0.01)
		assert_float(v.length()).is_equal_approx(d.step_speed, 0.01)
		n += 1
	assert_float(n * DT).is_between(0.5, 1.2)
	assert_float(s.stood).is_less(DT * 2.0)


## 첫 돌진은 서서 노려본 뒤 줄이 맞아야, 이어지는 돌진은 줄만 맞으면. 그래도 끝없이 미루지는 않는다.
func test_the_gate_waits_for_the_stand() -> void:
	var a := _attack(EnemyAttackData.Kind.CHARGE)
	s.gate(a, Vector2.RIGHT, DT, d)
	assert_float(a.hold_left).is_greater(0.0)
	a.hold_left = 0.0
	s.standing = true
	s.ripe = true
	s.gate(a, Vector2.RIGHT, DT, d)
	assert_float(a.hold_left).is_equal(0.0)
	s.gate(a, Vector2.LEFT, DT, d)
	assert_float(a.hold_left).is_greater(0.0)
	a.hold_left = 0.0
	s.ripe = false
	a._chained = true
	s.gate(a, Vector2.RIGHT, DT, d)
	assert_float(a.hold_left).is_equal(0.0)
	a._chained = false
	for i in ceili(d.wait_max / DT) + 2:
		a.hold_left = 0.0
		s.gate(a, Vector2.LEFT, DT, d)
	assert_float(a.hold_left).is_equal(0.0)


## 처음이 가장 빠르고 끝으로 갈수록 느려지되 되돌아가지 않고, 양 끝은 그대로.
func test_the_burst_is_fastest_first() -> void:
	assert_float(RiderStance.share(0.0, 0.8)).is_equal(0.0)
	assert_float(RiderStance.share(1.0, 0.8)).is_equal_approx(1.0, 0.0001)
	var last := INF
	for i in 10:
		var gone := RiderStance.share((i + 1) / 10.0, 0.8) - RiderStance.share(i / 10.0, 0.8)
		assert_float(gone).is_between(0.0, last)
		last = gone


## 중장 셋은 같은 짜임이고, 선 자리에서 돌진이 닿는다. 길이·예고는 예전 그대로.
func test_heavy_riders_can_charge_from_where_they_stand() -> void:
	for id: String in HEAVY:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_object(e.stance).is_not_null()
		assert_object(e.behaviour.gallop if e.behaviour else null).is_null()  # 대형·대장전 자리에서 빠지지 않게
		for a: EnemyAttackData in e.patterns:
			if a.kind == EnemyAttackData.Kind.CHARGE:
				assert_float(a.trigger_range).override_failure_message(id).is_greater_equal(e.stance.stand_px + e.stance.settle_px)
				assert_float(a.length).is_equal(380.0)
				assert_float(a.charge_time * e.stance.burst_mult).is_equal_approx(0.12, 0.001)
	for id: String in ["manchuria_ring_rider", "yodong_ring_rider"]:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_float(e.attack.trigger_range).is_greater_equal(e.behaviour.gallop.stand_px + e.behaviour.gallop.stand_band)


## 진짜 몸: 돌진 예고 동안 한 발도 안 나가고, 달린 뒤 버티고, 그 뒤에야 돌아선다.
func test_a_real_rider_stands_through_the_windup_and_braces_after() -> void:
	var hero: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	hero.add_child(h)
	add_child(hero)
	hero.set_physics_process(false)
	hero.health.max = 9999
	hero.health.current = 9999
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = hero
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	hero.global_position = Vector2(0, 300)
	var e: Enemy = sp.spawn_at(load("res://data/enemies/fg_rider.tres"), Vector2.ZERO)
	e.set_physics_process(false)
	e.global_position = Vector2.ZERO
	var a := e.attack
	a.data = a.patterns.filter(func(x: EnemyAttackData) -> bool: return x.kind == EnemyAttackData.Kind.CHARGE)[0]
	a.shot_gate = Callable()
	a.hold_left = 0.0
	assert_bool(a.begin_windup(Vector2.ZERO, hero)).is_true()
	assert_vector(RiderStance.busy_velocity(e)).is_equal(Vector2.ZERO)
	assert_vector(EnemySteer.busy(e)).is_equal(Vector2.ZERO)
	a._timer = DT * 0.5
	e._physics_process(DT)
	assert_object(e.charge_run).is_not_null()
	assert_float(e.charge_run.ease).is_greater(0.3)
	e.set_physics_process(true)
	hero.global_position = Vector2(0, -300)  # 등 뒤로 갔다
	var stood := 0.0
	for i in 120:
		await get_tree().physics_frame
		if a.state != EnemyAttack.State.RECOVER:
			break
		if not e.is_charging() and e.velocity.length() < 1.0:
			stood += DT
	assert_float(stood).is_between(0.3, 0.62)
