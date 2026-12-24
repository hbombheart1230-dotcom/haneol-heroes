extends GdUnitTestSuite
## 겨눈 적 붙잡기 (AimKeep, 사용자 12-23 "때리고 싶은 목표를 못 잡는 게 좀 들떨어지는 느낌"): 친 적을 끝까지, 옮기는 것은 걸어갈 때만.
## 27.1 (사용자 12-24 "세종 타겟팅이 더 안 좋아졌어"): 세종·사임당이 끝까지 붙잡는 것은 정예부터, 졸병은 매번 앞쪽 가까운 적.
## 숫자는 데이터(aim_keep.tres)에서 읽는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const DT := 1.0 / 60.0

var shots: Array[Vector2] = []


func before_test() -> void:
	AimKeepData.get_default().on = true
	shots = []


func after_test() -> void:
	AimKeepData.get_default().on = true
	EnemyAttack.active_windups = 0
	for c in get_children():
		if c is Projectile:
			remove_child(c)
			c.free()


func _attack(id: String, facing := Vector2.UP) -> AutoAttack:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/%s.tres" % id) as HeroData
	var a := AutoAttack.new()
	a.name = "AutoAttack"
	a.player = p
	a.data = p.hero.attack
	a.projectile_scene = PROJECTILE_SCENE
	a.projectile_parent = self
	p.add_child(a)
	add_child(p)
	p.set_physics_process(false)
	a.set_physics_process(false)
	p.facing = facing
	a.projectile_fired.connect(func(pr: Projectile) -> void: shots.append(pr.direction))
	return a


## rank: 0 졸병, 1 정예, 2 대장.
func _enemy(at: Vector2, rank := 0) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	var d := SOLDIER.duplicate() as EnemyData
	d.is_elite = rank == 1
	d.is_boss = rank == 2
	e.data = d
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.health.max = 99999
	e.health.current = 99999
	e.global_position = at
	return e


func _run(a: AutoAttack, list: Array, seconds: float) -> void:
	for i in roundi(seconds / DT):
		a.tick(DT, list)


## 칠 때까지 (손을 떠날 때까지) 굴린다.
func _hit(a: AutoAttack, list: Array) -> void:
	a.manual_strike(1, a.player.hero.kit.ranged_taps, list)
	_run(a, list, 0.4)


func test_trash_between_hero_and_boss_does_not_take_the_aim() -> void:
	for id in ["sejong", "shin_saimdang"]:
		var a := _attack(id)
		var boss := _enemy(Vector2(0, -200), 2)
		_hit(a, [boss])
		var trash := _enemy(Vector2(0, -60))
		_run(a, [boss, trash], 1.0)
		assert_object(RangedAim.target(a, [boss, trash])).override_failure_message(id).is_same(boss)
		AimKeepData.get_default().on = false  # 되돌리는 값 하나: 예전처럼 가까운 졸병
		assert_object(RangedAim.target(a, [boss, trash])).override_failure_message(id).is_same(trash)
		AimKeepData.get_default().on = true


## 대장에게서 물러나며 쏜다: 걷는 앞쪽에 졸병이 있어도 넘기지 않는다 (오래 걸어도).
func test_retreating_keeps_the_boss() -> void:
	var a := _attack("sejong")
	var boss := _enemy(Vector2(0, -300), 2)
	_hit(a, [boss])
	var list := [boss, _enemy(Vector2(0, 80)), _enemy(Vector2(40, 200))]
	a.player.move_input = Vector2.DOWN
	shots = []
	_run(a, list, 3.0)
	assert_object(a.keep.target).is_same(boss)
	assert_int(shots.size()).is_greater(1)
	for s: Vector2 in shots:
		assert_float(s.y).is_less(-0.9)


## 물러나는 쪽에 더 높은 적(대장)이 있으면 그리로 가는 것이다.
func test_walking_off_from_trash_to_the_boss_moves_the_aim() -> void:
	var a := _attack("sejong")
	var trash := _enemy(Vector2(0, -200))
	_hit(a, [trash])
	var boss := _enemy(Vector2(0, 300), 2)
	a.player.move_input = Vector2.DOWN
	_run(a, [trash, boss], AimKeepData.get_default().intent_sec + 0.1)
	assert_object(a.keep.target).is_same(boss)


func test_walking_toward_another_enemy_moves_the_aim() -> void:
	var k := AimKeepData.get_default()
	var a := _attack("sejong")
	var first := _enemy(Vector2(0, -300), 2)
	_hit(a, [first])
	var other := _enemy(Vector2(300, 0))
	var list := [first, other]
	a.player.move_input = Vector2.RIGHT.rotated(deg_to_rad(-k.intent_deg * 0.6))
	_run(a, list, k.intent_sec * 0.5)
	assert_object(a.keep.target).is_same(first)  # 스치는 걸음은 아님
	_run(a, list, k.intent_sec + k.intent_every)
	assert_object(RangedAim.target(a, list)).is_same(other)  # 졸병에게 걸어가면 대장을 저절로 다시 고르지 않는다
	a.player.move_input = Vector2.ZERO
	_run(a, list, 0.3)
	assert_object(RangedAim.target(a, list)).is_same(other)


## 지금 대상도 걷는 쪽이면 옮기지 않는다. 서 있어도 그대로.
func test_same_direction_or_standing_keeps() -> void:
	var a := _attack("sejong")
	var boss := _enemy(Vector2(0, -400), 2)
	_hit(a, [boss])
	var list := [boss, _enemy(Vector2(30, -200))]
	_run(a, list, 1.0)
	a.player.move_input = Vector2.UP
	_run(a, list, 1.0)
	assert_object(a.keep.target).is_same(boss)


func test_target_dying_mid_throw_goes_to_the_next() -> void:
	var a := _attack("sejong")
	var first := _enemy(Vector2(0, -300))
	var next := _enemy(Vector2(300, 0))
	a.manual_strike(1, true, [first, next])
	assert_object(a.keep.last).is_same(first)
	assert_array(shots).is_empty()  # 아직 손에 있다
	first.health.current = 0
	for i in 60:
		if shots.is_empty():
			a.tick(DT, [first, next])
	assert_int(shots.size()).is_equal(1)
	assert_float(shots[0].x).is_greater(0.9)
	assert_object(a.keep.last).is_same(next)


func test_hidden_leaping_or_gone_target_is_dropped() -> void:
	var a := _attack("sejong")
	var boss := _enemy(Vector2(0, -300), 2)
	var trash := _enemy(Vector2(0, -350))
	_hit(a, [boss, trash])
	assert_object(a.keep.target).is_same(boss)
	var s := EnemyLeap.new()
	s.name = String(EnemyLeap.NODE)
	s.enemy = boss
	boss.add_child(s)
	assert_object(RangedAim.target(a, [boss, trash])).is_same(trash)
	boss.remove_child(s)
	s.free()
	assert_bool(AimKeep.seen(boss, Vector2.ZERO, Rect2(-100, -100, 200, 200))).is_false()  # 화면 밖
	assert_bool(AimKeep.seen(boss, Vector2.ZERO, Rect2(-400, -400, 800, 800))).is_true()
	boss.global_position = Vector2(0, -AimKeepData.get_default().keep_px - 10.0)
	a.tick(DT, [boss, trash])
	assert_object(a.keep.target).is_not_same(boss)


## 첫 대상: 보는 쪽 먼저, 비슷하면 대장 > 정예 > 졸병.
func test_first_choice_facing_then_rank() -> void:
	var a := _attack("sejong", Vector2.UP)
	var boss := _enemy(Vector2(20, -300), 2)
	var elite := _enemy(Vector2(-20, -290), 1)
	var trash := _enemy(Vector2(0, -280))
	assert_object(RangedAim.target(a, [trash, elite, boss])).is_same(boss)
	assert_object(RangedAim.target(a, [trash, elite])).is_same(elite)
	var behind := _enemy(Vector2(0, 250), 2)
	assert_object(RangedAim.target(a, [trash, behind])).is_same(trash)  # 등 뒤 대장보다 앞 졸병


## 필살 답 물체: 곁에 서면 예전 규칙대로 그것을 치고, 대장은 잊지 않는다. 멀면 대장.
func test_answer_objects_follow_the_old_rule() -> void:
	var a := _attack("sejong")
	var boss := _enemy(Vector2(0, -160), 2)
	_hit(a, [boss])
	var chain := _enemy(Vector2(0, 100))
	chain.set_meta(PilsalChainGauge.LEFT, 1.0)
	chain.add_to_group(BossPilsalAnswer.GROUP)
	assert_object(RangedAim.nearest_rule(a, [boss, chain])).is_same(chain)
	assert_object(RangedAim.target(a, [boss, chain])).is_same(chain)
	_hit(a, [boss, chain])
	assert_object(a.keep.target).is_same(boss)
	chain.global_position = Vector2(0, 400)
	assert_object(RangedAim.target(a, [boss, chain])).is_same(boss)


## 무리: 큰 적이 하나 섞이면 그 적은 끝까지, 졸병뿐이면 늘 가까운 쪽 (코앞이 비지 않게).
func test_crowd_keeps_the_big_one_but_not_the_trash() -> void:
	var a := _attack("sejong")
	var list: Array = []
	for i in 100:
		list.append(_enemy(Vector2.from_angle(TAU * i / 100.0) * (120.0 + (i * 37) % 300)))
	_hit(a, list)
	assert_object(a.keep.target).is_null()
	var near := _enemy(Vector2(0, 60))
	assert_object(RangedAim.target(a, list + [near])).is_same(near)
	var elite := _enemy(Vector2(0, -50), 1)
	_hit(a, list + [elite])
	assert_object(a.keep.target).is_same(elite)
	elite.global_position = Vector2(0, -400)
	_run(a, list + [near, elite], 1.0)
	assert_object(RangedAim.target(a, list + [near, elite])).is_same(elite)


## 사용자 12-24: 처음 친 먼 졸병을 두고 물러나는데 다른 졸병이 코앞에 붙으면 코앞부터 (등 뒤여도).
func test_retreating_from_trash_hits_the_one_at_my_feet() -> void:
	for id in ["sejong", "shin_saimdang"]:
		var a := _attack(id)
		var far := _enemy(Vector2(0, -180))
		_hit(a, [far])
		var near := _enemy(Vector2(0, -70))
		var ahead := _enemy(Vector2(0, 210))
		a.player.move_input = Vector2.DOWN
		assert_object(RangedAim.target(a, [far, near, ahead])).override_failure_message(id).is_same(near)


## 비슷한 거리의 두 졸병 사이에서는 방금 치던 쪽.
func test_two_trash_at_the_same_distance_do_not_flicker() -> void:
	var a := _attack("sejong")
	var one := _enemy(Vector2(-60, -200))
	_hit(a, [one])
	var two := _enemy(Vector2(60, -190))
	assert_object(RangedAim.target(a, [one, two])).is_same(one)
	two.global_position = Vector2(60, -120)
	assert_object(RangedAim.target(a, [one, two])).is_same(two)


## 큰 적을 치는 중엔 졸병이 코앞에 붙어도 큰 적. 졸병을 치는 중에 큰 적 쪽으로 손을 밀면 큰 적.
func test_push_toward_the_big_one_takes_it() -> void:
	var k := AimKeepData.get_default()
	var a := _attack("sejong")
	var trash := _enemy(Vector2(0, -150))
	_hit(a, [trash])
	var boss := _enemy(Vector2(0, -500), 2)  # 졸병과 같은 쪽
	var list := [trash, boss]
	assert_object(RangedAim.target(a, list)).is_same(trash)
	a.player.move_input = Vector2.UP
	_run(a, list, k.intent_sec + k.intent_every * 2.0)
	assert_object(RangedAim.target(a, list)).is_same(boss)
	a.player.move_input = Vector2.ZERO
	trash.global_position = Vector2(0, 80)
	assert_object(RangedAim.target(a, list)).is_same(boss)


## 내닫기 뒤 첫 한 발은 내달은 쪽, 그 다음은 다시 붙잡은 대장. 뒤로 빠지기는 그대로.
func test_first_shot_after_a_dash_goes_that_way() -> void:
	var a := _attack("sejong")
	var boss := _enemy(Vector2(0, -300), 2)
	_hit(a, [boss])
	var side := _enemy(Vector2(400, 0))
	var list := [boss, side]
	a.player._dash_dir = Vector2.RIGHT
	a.player._dash_time_left = 0.1
	a.player.dash_kind = DashDirection.Kind.SIDE
	a.keep.tick(a, DT, list)
	a.player._dash_time_left = 0.0
	shots = []
	_hit(a, list)
	assert_float(shots[0].x).is_greater(0.9)
	assert_object(RangedAim.target(a, list)).is_same(boss)
	a.player._dash_time_left = 0.1
	a.player.dash_kind = DashDirection.Kind.BACK
	a.keep.tick(a, DT, list)
	a.player._dash_time_left = 0.0
	assert_object(RangedAim.target(a, list)).is_same(boss)


## 넷째 기술·기 모으기 자리도 숨은 적에게 가지 않는다.
func test_skills_skip_hidden_and_dead() -> void:
	var a := _attack("sejong")
	var gone := _enemy(Vector2(0, -100))
	var s := EnemyLeap.new()
	s.name = String(EnemyLeap.NODE)
	s.enemy = gone
	gone.add_child(s)
	var dead := _enemy(Vector2(0, -150))
	dead.health.current = 0
	var live := _enemy(Vector2(0, -300))
	var ctx := SkillContext.new()
	ctx.player = a.player
	ctx.enemy_source = func() -> Array: return [gone, dead, live]
	assert_object(SkillAim.target(ctx)).is_same(live)
	assert_object(RangedAim.target(a, [gone, dead, live])).is_same(live)


## 사임당: 대장이 붓 닿는 곳 밖이면 곁의 졸병을 치지만 대장을 잊지 않는다.
func test_saimdang_hits_the_near_one_but_remembers() -> void:
	var a := _attack("shin_saimdang")
	var boss := _enemy(Vector2(0, -150), 2)
	_hit(a, [boss])
	boss.global_position = Vector2(0, -320)
	var trash := _enemy(Vector2(100, 0))
	assert_object(RangedAim.target(a, [boss, trash])).is_same(trash)
	_hit(a, [boss, trash])
	assert_object(a.keep.target).is_same(boss)
	boss.global_position = Vector2(0, -150)
	assert_object(RangedAim.target(a, [boss, trash])).is_same(boss)


## 순신·광개토: 칼 닿는 곳에서만 붙잡고, 벗어나면 예전 그대로 가장 가까운 적. 첫 대상도 예전 그대로.
func test_melee_heroes_only_within_reach() -> void:
	for id in ["yi_sun_sin", "gwanggaeto"]:
		var a := _attack(id)
		var far := _enemy(Vector2(0, -130), 2)
		var near := _enemy(Vector2(0, 90))
		assert_object(RangedAim.target(a, [far, near])).override_failure_message(id).is_same(near)
		_hit(a, [far])
		assert_object(RangedAim.target(a, [far, near])).override_failure_message(id).is_same(far)
		a.player.move_input = Vector2.DOWN  # 다른 적에게 걸으면 바로 (예전처럼 이동이 먼저)
		assert_object(RangedAim.target(a, [far, near])).override_failure_message(id).is_same(near)
		a.player.move_input = Vector2.ZERO
		far.global_position = Vector2(0, -a.stats().melee_range - 30.0)
		assert_object(RangedAim.target(a, [far, near])).override_failure_message(id).is_same(near)


## 세종 기술도 치던 적에게 (SkillAim), 반격은 여전히 막 공격한 적.
func test_sejong_skills_land_on_the_kept_target() -> void:
	var a := _attack("sejong")
	var boss := _enemy(Vector2(0, -400), 2)
	_hit(a, [boss])
	var trash := _enemy(Vector2(0, -100))
	var ctx := SkillContext.new()
	ctx.player = a.player
	ctx.enemy_source = func() -> Array: return [boss, trash]
	assert_object(SkillAim.target(ctx)).is_same(boss)
	trash.attack.state = EnemyAttack.State.WINDUP
	assert_object(SkillAim.target(ctx, true)).is_same(trash)
