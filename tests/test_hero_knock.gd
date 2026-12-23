extends GdUnitTestSuite
## 영웅 날아감·뜸 (HeroKnock·HeroKnockRun·HeroKnockFx, 메인 12-08): 어떤 공격이 무엇인지 (규칙·덮기), 거리·쓰러짐·무적·낙법,
## 벽 튕김 한 번, 날아가는 길의 적 한 번씩, 우두머리 큰 한 방은 큰 한 방 밀림 대신. 숫자는 데이터에서 읽는다.

const DT := 1.0 / 60.0
const SOLDIER := preload("res://data/enemies/jurchen_soldier.tres")


func after_test() -> void:
	GameTime.reset()


func _d() -> HeroKnockData:
	return HeroKnockData.get_default()


func _atk(kind: EnemyAttackData.Kind) -> EnemyAttackData:
	var a := EnemyAttackData.new()
	a.kind = kind
	return a


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	var v := Node2D.new()
	v.name = "PlayerView"
	p.add_child(v)
	add_child(p)
	p.set_physics_process(false)
	return p


func _enemy(at: Vector2, boss: bool) -> Enemy:
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	var ed := SOLDIER.duplicate() as EnemyData
	ed.is_boss = boss
	e.data = ed
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	return e


## 날기를 끝까지 (또는 seconds초) 돌린다: 간 거리.
func _run(p: Player, seconds: float) -> Vector2:
	var pos := Vector2.ZERO
	var t := 0.0
	while t < seconds:
		t += DT
		pos += p.compute_velocity(DT) * DT
	return pos


func test_rules_and_override() -> void:
	var d := _d()
	assert_int(d.knock_for(_atk(EnemyAttackData.Kind.CHARGE), true, true)).is_equal(HeroKnockData.Knock.FLY)
	assert_int(d.knock_for(_atk(EnemyAttackData.Kind.SLAM), true, true)).is_equal(HeroKnockData.Knock.SLAM)  # 내려찍기는 안 뜬다 (12-23)
	assert_int(d.knock_for(_atk(EnemyAttackData.Kind.SHOCKWAVE), true, true)).is_equal(HeroKnockData.Knock.LAUNCH)
	assert_int(d.knock_for(_atk(EnemyAttackData.Kind.THRUST), true, true)).is_equal(HeroKnockData.Knock.PUSH)
	assert_int(d.knock_for(_atk(EnemyAttackData.Kind.CHARGE), false, true)).is_equal(HeroKnockData.Knock.NONE)  # 우두머리만
	assert_int(d.knock_for(_atk(EnemyAttackData.Kind.CHARGE), true, false)).is_equal(HeroKnockData.Knock.NONE)  # 큰 한 방만
	assert_int(d.knock_for(_atk(EnemyAttackData.Kind.SHOOT), true, true)).is_equal(HeroKnockData.Knock.NONE)
	var pushy := _atk(EnemyAttackData.Kind.SHOCKWAVE)
	pushy.push_distance = 150.0
	assert_int(d.knock_for(pushy, true, true)).is_equal(HeroKnockData.Knock.NONE)  # 제 밀치기가 있으면 그것만
	var own := _atk(EnemyAttackData.Kind.SLAM)
	own.hero_knock = HeroKnockData.Knock.FLY
	assert_int(d.knock_for(own, false, false)).is_equal(HeroKnockData.Knock.FLY)  # 공격 칸에서 정하면 누구든
	own.hero_knock = HeroKnockData.Knock.NONE
	assert_int(d.knock_for(own, true, true)).is_equal(HeroKnockData.Knock.NONE)


func test_fly_distance_down_and_invuln() -> void:
	var d := _d()
	var p := _player()
	p.move_input = Vector2.LEFT  # 날아가는 동안 손은 안 먹는다
	p.knock.start(HeroKnockData.Knock.FLY, Vector2.RIGHT, d)
	assert_bool(p.is_invulnerable()).is_true()
	var moved := _run(p, d.fly_time + DT)
	assert_float(moved.x).is_equal_approx(d.fly_px, 2.0)
	assert_int(p.knock.phase).is_equal(HeroKnock.Phase.DOWN)
	_run(p, d.down_time + DT)
	assert_bool(p.knock.active()).is_false()
	assert_bool(p.is_invulnerable()).is_true()  # 일어난 뒤 잠깐
	_run(p, d.rise_invuln + DT)
	assert_bool(p.is_invulnerable()).is_false()


func test_launch_rises_and_lands_near() -> void:
	var d := _d()
	var p := _player()
	p.knock.start(HeroKnockData.Knock.LAUNCH, Vector2.UP, d)
	var peak := 0.0
	var pos := Vector2.ZERO
	var t := 0.0
	while t < d.launch_time + DT:
		t += DT
		pos += p.compute_velocity(DT) * DT
		peak = maxf(peak, p.knock.lift())
	assert_float(peak).is_greater(d.launch_height * 0.9)
	assert_float(-pos.y).is_equal_approx(d.launch_px, 2.0)
	assert_int(p.knock.lands).is_equal(1)


func test_tech_on_landing_only() -> void:
	var d := _d()
	var p := _player()
	p.knock.start(HeroKnockData.Knock.FLY, Vector2.RIGHT, d)
	_run(p, d.fly_time * 0.3)
	assert_bool(p.knock.request_tech()).is_false()  # 한창 나는 중: 안 됨
	_run(p, d.fly_time)
	assert_int(p.knock.phase).is_equal(HeroKnock.Phase.DOWN)
	assert_bool(p.knock.request_tech()).is_true()  # 착지 순간: 낙법
	assert_bool(p.knock.active()).is_false()
	assert_bool(p.knock.teched()).is_true()
	p.knock.start(HeroKnockData.Knock.FLY, Vector2.RIGHT, d)
	_run(p, d.fly_time + d.tech_window + 0.05)
	assert_bool(p.knock.request_tech()).is_false()  # 늦음: 쓰러진 채
	assert_bool(p.knock.active()).is_true()


func test_tech_pressed_just_before_landing() -> void:
	var d := _d()
	var p := _player()
	p.knock.start(HeroKnockData.Knock.FLY, Vector2.RIGHT, d)
	_run(p, d.fly_time - d.tech_early * 0.5)
	p.knock.request_tech()
	_run(p, d.tech_early)
	assert_bool(p.knock.active()).is_false()
	assert_bool(p.knock.teched()).is_true()


func test_dash_refused_while_flying() -> void:
	var p := _player()
	p.knock.start(HeroKnockData.Knock.FLY, Vector2.RIGHT, _d())
	assert_bool(p.request_dash(Vector2.UP)).is_false()


func test_wall_bounces_once() -> void:
	var d := _d()
	var p := _player()
	p.knock.start(HeroKnockData.Knock.FLY, Vector2.RIGHT, d)
	p.compute_velocity(DT)
	HeroKnockRun.after_move(p, Vector2.ZERO, Vector2(20, 0))  # 가려던 만큼 못 감 = 벽
	assert_int(p.knock.walls).is_equal(1)
	assert_float(p.compute_velocity(DT).x).is_less(0.0)  # 튕겨 나온다
	HeroKnockRun.after_move(p, Vector2.ZERO, Vector2(-20, 0))
	assert_int(p.knock.walls).is_equal(1)  # 한 번만
	var launch := _player()
	launch.knock.start(HeroKnockData.Knock.LAUNCH, Vector2.RIGHT, d)
	assert_bool(launch.knock.wall_hit()).is_false()  # 뜸은 벽 튕김 없음


func test_path_enemies_hit_once() -> void:
	var p := _player()
	p.knock.start(HeroKnockData.Knock.FLY, Vector2.RIGHT, _d())
	var on_path := _enemy(p.global_position + Vector2(10, 0), false)
	var far := _enemy(p.global_position + Vector2(0, 300), false)
	var hp0 := on_path.health.current
	assert_int(HeroKnockRun.path_hits(p, [on_path, far], _d())).is_equal(1)
	assert_int(on_path.health.current).is_less(hp0)
	assert_float(on_path.knockback.length()).is_greater(0.0)
	assert_int(far.health.current).is_equal(far.health.max)
	assert_int(HeroKnockRun.path_hits(p, [on_path, far], _d())).is_equal(0)  # 한 번씩만


func test_boss_big_hit_knocks_instead_of_push() -> void:
	var p := _player()
	var e := _enemy(p.global_position + Vector2(-60, 0), true)
	e.attack.data = _atk(EnemyAttackData.Kind.CHARGE)
	e.attack.data.damage = BigHit.DATA.min_damage + 10
	e.attack.hit_damage = func(_d2: EnemyAttackData, _p: Player) -> int: return 30
	EnemyActions.control(e, e.attack.data, p)
	assert_bool(p.knock.flying()).is_true()
	assert_bool(p.cc_guard.pushing()).is_false()
	assert_float(p.knock.dir().x).is_greater(0.9)  # 우두머리 반대쪽
	assert_int(HeroKnockRun.path_hits(p, [e], _d())).is_equal(0)  # 친 우두머리는 길에서 안 맞음
	var guarded := _player()
	guarded.cc_guard.take(null, 0.2, 1.0)  # 제어 뒤 버팀 중
	var b2 := _enemy(guarded.global_position + Vector2(-60, 0), true)
	b2.attack.data = e.attack.data
	b2.attack.hit_damage = e.attack.hit_damage
	assert_bool(HeroKnockRun.try_start(b2, b2.attack.data, guarded)).is_false()
	var grunt := _player()
	var g := _enemy(grunt.global_position + Vector2(-60, 0), false)
	g.attack.data = _atk(EnemyAttackData.Kind.CHARGE)
	g.attack.data.damage = BigHit.DATA.min_damage + 10
	g.attack.hit_damage = func(_d2: EnemyAttackData, _p: Player) -> int: return 30
	EnemyActions.control(g, g.attack.data, grunt)
	assert_bool(grunt.knock.active()).is_false()  # 정예·중간은 큰 한 방 밀림 그대로


func test_fx_lifts_lies_and_returns() -> void:
	var d := _d()
	var p := _player()
	var fx: HeroKnockFx = auto_free(HeroKnockFx.new())
	fx.player = p
	add_child(fx)
	fx._process(DT)
	var view := p.get_node("PlayerView") as Node2D
	p.knock.start(HeroKnockData.Knock.LAUNCH, Vector2.RIGHT, d)
	var top := 0.0
	var t := 0.0
	while t < d.launch_time + DT:
		t += DT
		p.compute_velocity(DT)
		fx._process(DT)
		top = minf(top, view.position.y)
	assert_float(-top).is_greater(d.launch_height * 0.9)  # 몸이 떴다 (그림자는 PlayerViewDraw가 땅에)
	assert_float(absf(view.rotation)).is_equal_approx(deg_to_rad(d.down_deg), 0.01)  # 누움
	assert_int(fx.mark_count()).is_greater(0)  # 먹 먼지
	t = 0.0
	while t < d.down_time + d.rise_time + 0.1:
		t += DT
		p.compute_velocity(DT)
		fx._process(DT)
	assert_float(view.rotation).is_equal_approx(0.0, 0.0001)
	assert_float(view.position.y).is_equal_approx(0.0, 0.0001)
