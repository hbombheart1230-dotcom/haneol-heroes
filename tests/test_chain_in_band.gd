extends GdUnitTestSuite
## 빗나간 쇠사슬은 예고 띠 안에만 놓인다 (37): 맞지 않은 영웅 위를 지나가 맞은 것처럼 보이던 것.


func _off(at: Vector2, from: Vector2, dir: Vector2) -> float:
	return absf((at - from).dot(dir.orthogonal()))


## 순수: 옆으로 벗어난 점만 가장자리로, 띠 안의 점과 길이 방향은 그대로.
func test_only_the_stray_points_move() -> void:
	var pts := PackedVector2Array([Vector2.ZERO, Vector2(50, 10), Vector2(100, 90), Vector2(150, -80), Vector2(200, 0)])
	var out := ChainLinks.kept(pts, Vector2.ZERO, Vector2.RIGHT, 30.0)
	assert_vector(out[1]).is_equal(pts[1])
	assert_vector(out[2]).is_equal(Vector2(100, 30))
	assert_vector(out[3]).is_equal(Vector2(150, -30))
	assert_vector(out[4]).is_equal(pts[4])


## 진짜 빗나가는 길(BossChainView.miss)로: 와키 두 쇠사슬 다, 손 앞 4분의 1을 지나면 늘 띠 안. 놓은 뒤에는 손 쪽 끝도 띠로 내려온다.
func test_a_missed_chain_stays_inside_the_band() -> void:
	var d := load("res://data/enemies/waegun_commander.tres") as EnemyData
	var hooks: Array[EnemyAttackData] = []
	for a: EnemyAttackData in d.patterns + d.phases[0].patterns:
		if a and a.debuff and a.kind == EnemyAttackData.Kind.PULL and not hooks.has(a):
			hooks.append(a)
	assert_int(hooks.size()).is_greater(0)
	for hook in hooks:
		for deg in [0.0, 60.0, 90.0, 180.0, 240.0]:
			var e := auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate()) as Enemy
			e.data = d
			add_child(e)
			e.set_physics_process(false)
			var dir := Vector2.from_angle(deg_to_rad(deg))
			e.attack.data = hook
			e.attack.aim_origin = e.global_position
			e.attack.aim_dir = dir
			var v := BossChainView.make(e)
			v.set_process(false)
			v.miss(e.attack.charge_end())
			var half := hook.width * 0.5
			for i in 30:
				v._process(1.0 / 60.0)
				var pts := v._links.a.points
				var free := ceili(pts.size() * 0.25) if i < 15 else 0
				for k in range(free, pts.size()):
					assert_float(_off(pts[k], e.global_position, dir)).override_failure_message("%s %s° %d틀 %d점" % [hook.resource_name, deg, i, k]).is_less_equal(half)
				for p in pts:  # 띠의 먼 끝을 지나치지 않는다
					assert_float((p - e.attack.charge_end()).dot(dir)).is_less_equal(1.0)
				for k in range(1, pts.size() if i >= 15 else 0):  # 접히지 않고 곧게 눕는다
					assert_float((pts[k] - pts[k - 1]).dot(dir)).is_greater(0.0)
			v.free()


## 맞은 사슬과 다른 사슬은 예전 그대로 (막는 띠 없음).
func test_other_chains_are_free() -> void:
	var host := auto_free(Node2D.new()) as Node2D
	add_child(host)
	assert_float(ChainLinks.make(host, BossChainView.LINKS, Color.BLACK, Vector2.ZERO).band_half).is_equal(0.0)
