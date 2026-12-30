extends GdUnitTestSuite
## 와키 쇠사슬은 맞는 틀에 이미 영웅에게 닿아 있다 (39). 맞는 때는 예고 그대로, 비켜나면 걸리지 않고 겨눈 줄로만 간다.

const DT := 1.0 / 60.0

var _was: Feedback


func before_test() -> void:
	_was = Feedback.instance
	Feedback.instance = null


func after_test() -> void:
	Feedback.instance = _was
	EnemyAttack.active_windups = 0


## 예고를 진짜로 굴린다: [결과, 맞는 틀의 사슬 끝, 그 앞 틀까지 걸린 초, 마지막으로 휘돌리던 틀의 끝].
func _run(aside: bool, at: Vector2 = Vector2(0, 320)) -> Array:
	var player: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = at
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load("res://data/enemies/waegun_commander.tres")
	add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector2.ZERO
	e.target = player
	for d: EnemyAttackData in e.data.patterns + e.data.phases[0].patterns:
		if d and d.debuff and d.kind == EnemyAttackData.Kind.PULL:
			e.attack.data = d
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	var v := BossChainView.make(e)
	v.set_process(false)
	var secs := 0.0
	var spun := Vector2.ZERO
	for i in 300:
		v._process(DT)
		if not v._leads:
			spun = v._tip
		elif aside:
			player.global_position = at + at.orthogonal().normalized() * 200.0
		secs += DT
		var r := e.attack.tick(DT, e.global_position, player)
		if r != EnemyAttack.Result.NONE:
			return [r, v, secs, spun, player, e]
	return []


func test_the_chain_has_arrived_when_the_blow_lands() -> void:
	var got := _run(false)
	assert_int(got[0]).is_equal(EnemyAttack.Result.HIT)
	var v: BossChainView = got[1]
	var chest: Vector2 = (got[4] as Player).global_position + BossChainView.CHEST
	assert_float((got[3] as Vector2).distance_to(chest)).is_greater(150.0)  # 그 앞까지는 머리 위에서 돈다
	assert_float(v._tip.distance_to(chest)).is_less(70.0)
	assert_float(got[2]).is_equal_approx((got[5] as Enemy).attack.data.windup, 0.05)  # 맞는 때는 그대로
	v.catch_hero(got[4])
	assert_int(v.phase).is_equal(BossChainView.Phase.HOLD)
	v._process(DT)
	assert_float(v._links.a.points[-1].distance_to(chest)).is_less(1.0)
	v.free()


func test_a_dodged_chain_stays_on_the_aimed_line() -> void:
	var got := _run(true)
	assert_int(got[0]).is_equal(EnemyAttack.Result.MISSED)
	var v: BossChainView = got[1]
	assert_float(absf(v._tip.x)).is_less(40.0)  # 옆으로 비킨 영웅(x 200)을 따라가지 않는다
	v.miss((got[5] as Enemy).attack.charge_end())
	assert_int(v.phase).is_equal(BossChainView.Phase.THROWN)
	v.free()


## 손을 떠난 뒤 비켜나도 사슬은 띠의 먼 끝을 지나치지 않고 띠 안에 놓인다.
func test_a_chain_already_in_flight_stops_at_the_end_of_the_band() -> void:
	for deg: float in [0.0, 60.0, 90.0, 180.0, 270.0]:
		var dir := Vector2.from_angle(deg_to_rad(deg))
		var got := _run(true, dir * 455.0)
		assert_int(got[0]).is_equal(EnemyAttack.Result.MISSED)
		var v: BossChainView = got[1]
		var a: EnemyAttack = (got[5] as Enemy).attack
		assert_bool(v._leads).is_true()
		v.miss(a.charge_end())
		for i in 30:
			v._process(DT)
			var pts := v._links.a.points
			for k in pts.size():
				assert_float((pts[k] - a.charge_end()).dot(a.aim_dir)).override_failure_message("%s° %d틀 %d점" % [deg, i, k]).is_less_equal(1.0)
				if k >= ceili(pts.size() * 0.25) or i >= 15:
					assert_float(absf((pts[k] - a.aim_origin).dot(a.aim_dir.orthogonal()))).is_less_equal(a.data.width * 0.5)
		v.free()
