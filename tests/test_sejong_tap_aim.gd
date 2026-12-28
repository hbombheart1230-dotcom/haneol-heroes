extends GdUnitTestSuite
## 세종 평타가 몹을 안 보고 뒤로 쏨 (시험판 5): 손 탭은 사거리(600px) 안에 적이 없으면 바라보는 쪽(= 물러나며 걷던 쪽,
## 적 반대)으로 쐈다. 고침: 사거리 밖이라도 manual_aim_far(데이터, 세종 1100px) 안 가장 가까운 적 쪽으로. 근접 영웅은 끔(0).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const SEJONG := preload("res://data/heroes/sejong.tres")


func after_test() -> void:
	EnemyAttack.active_windups = 0
	for c in get_children():
		if c is Projectile:
			remove_child(c)
			c.free()


func _shot_dir(enemy_at: Vector2, facing: Vector2) -> Vector2:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = SEJONG
	add_child(p)
	p.set_physics_process(false)
	p.facing = facing
	var a: AutoAttack = auto_free(AutoAttack.new())
	a.player = p
	a.data = SEJONG.attack
	a.projectile_scene = PROJECTILE_SCENE
	a.projectile_parent = self
	add_child(a)
	a.set_physics_process(false)
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = enemy_at
	var got := [Vector2.ZERO]
	a.ranged_windup.connect(func(d: Vector2) -> void: got[0] = d)
	a.manual_strike(1, true, [e])
	return got[0]


func test_tap_aims_at_enemy_beyond_range_not_backward() -> void:
	# 왼쪽 800px 적 (사거리 600 밖, 화면 안), 영웅은 오른쪽으로 걷다 멈춤 → 왼쪽(적 쪽)으로 쏜다.
	assert_float(SEJONG.attack.manual_aim_far).is_greater(SEJONG.attack.ranged_range)
	var d := _shot_dir(Vector2(-800, 0), Vector2.RIGHT)
	assert_float(d.x).is_less(-0.99)


func test_tap_still_faces_when_no_enemy_nearby() -> void:
	var d := _shot_dir(Vector2(-2000, 0), Vector2.RIGHT)  # 화면 밖 멀리: 예전처럼 바라보는 쪽
	assert_float(d.x).is_greater(0.99)


func test_in_range_enemy_unchanged_and_melee_heroes_off() -> void:
	assert_float(_shot_dir(Vector2(0, 300), Vector2.RIGHT).y).is_greater(0.99)
	for id in ["yi_sun_sin", "gwanggaeto", "shin_saimdang"]:
		assert_float((load("res://data/heroes/%s.tres" % id) as HeroData).attack.manual_aim_far).override_failure_message(id).is_equal(0.0)


## 탭 한 번을 손에서 떠날 때까지 굴려, 실제로 나간 탄 방향들.
func _released_shots(enemy_at: Vector2, manual: bool) -> Array:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = SEJONG
	add_child(p)
	p.set_physics_process(false)
	p.facing = Vector2.RIGHT
	var a: AutoAttack = auto_free(AutoAttack.new())
	a.player = p
	a.data = SEJONG.attack
	a.projectile_scene = PROJECTILE_SCENE
	a.projectile_parent = self
	add_child(a)
	a.set_physics_process(false)
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = enemy_at
	var out: Array = []
	a.projectile_fired.connect(func(pr: Projectile) -> void: out.append(pr.direction))
	if manual:
		a.manual_strike(1, true, [e])
	for i in 60:  # 1초: 손을 떠나는 순간(release_delay)까지
		a.tick(1.0 / 60.0, [e])
	return out


## 시험판 6: 사거리(600) 밖 먼 적(800)에 탭하면 그쪽으로 던지는 동작은 나오는데, 손을 떠날 때 600 안에서만 다시 겨눠 탄이 0발.
## 손 탭은 떠날 때도 manual_aim_far(1100)까지 겨눈다. 자동 평타는 예전처럼 사거리 안에서만.
func test_tap_on_far_enemy_actually_releases_toward_it() -> void:
	var shots := _released_shots(Vector2(-800, 0), true)
	assert_int(shots.size()).is_greater(0)
	for d: Vector2 in shots:
		assert_float(d.x).is_less(-0.9)


## 33 (사용자 12-28 "세로 끝까지"): 저절로 나가는 평타도 aim_reach까지. 그 밖은 그대로 안 쏜다.
func test_auto_attack_reaches_aim_reach_and_no_further() -> void:
	var r := SEJONG.attack.aim_reach
	assert_float(r).is_greater_equal(900.0)
	assert_array(_released_shots(Vector2(-r + 20.0, 0), false)).is_not_empty()
	assert_array(_released_shots(Vector2(-r - 60.0, 0), false)).is_empty()


## 글자가 겨눈 끝까지 정말 날아간다 (화면 밖에서는 수명이 다하면 사라지므로).
func test_letter_flies_the_whole_reach() -> void:
	var d := SEJONG.attack
	assert_float(d.ranged_speed).is_equal(1600.0)
	assert_float(d.ranged_speed * d.ranged_lifetime).is_greater_equal(d.aim_reach)
	for id in ["yi_sun_sin", "gwanggaeto", "shin_saimdang"]:
		assert_float((load("res://data/heroes/%s.tres" % id) as HeroData).attack.aim_reach).override_failure_message(id).is_equal(0.0)


## 카메라가 있는 판: [영웅의 평타, 보이는 화면].
func _seen_rig() -> Array:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = SEJONG
	add_child(p)
	p.set_physics_process(false)
	p.facing = Vector2.UP
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	await get_tree().process_frame
	var a: AutoAttack = auto_free(AutoAttack.new())
	a.player = p
	a.data = SEJONG.attack
	a.projectile_scene = PROJECTILE_SCENE
	a.projectile_parent = self
	add_child(a)
	a.set_physics_process(false)
	return [a, CameraView.settled_rect(get_viewport())]


func _foe(at: Vector2, change := Callable()) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER.duplicate()
	if change.is_valid():
		change.call(e.data)
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	return e


## 사용자 12-28 "안보여도 쳐 그냥 감으로": 보이는 적이 먼저, 없으면 화면 밖의 가장 가까운 적.
func test_seen_foe_first_then_nearest_unseen() -> void:
	var rig: Array = await _seen_rig()
	var a: AutoAttack = rig[0]
	var v: Rect2 = rig[1]
	assert_bool(v.has_area()).is_true()
	var off := _foe(Vector2(v.end.x + 80.0, 0))
	var off_far := _foe(Vector2(v.position.x - 200.0, 0))
	var on := _foe(Vector2(0, v.position.y + 10.0))  # 화면 맨 위, 화면 밖 적보다 멀 수 있다
	assert_object(RangedAim.target(a, [off, off_far, on])).is_same(on)
	assert_object(RangedAim.target(a, [off_far, off])).is_same(off)
	assert_object(RangedAim.target(a, [_foe(Vector2(v.end.x + SEJONG.attack.aim_reach, 0))])).is_null()


## 전장 끝에 서면 카메라가 막혀 반대쪽 화면 끝이 900보다 멀다: 보이는 적은 거기까지 (aim_reach_seen).
func test_seen_foe_is_reached_past_aim_reach() -> void:
	var rig: Array = await _seen_rig()
	var a: AutoAttack = rig[0]
	var v: Rect2 = rig[1]
	a.player.global_position = Vector2(0, v.end.y - 5.0)
	var top := _foe(Vector2(0, v.position.y + 5.0))
	assert_float(top.global_position.distance_to(a.player.global_position)).is_less(SEJONG.attack.aim_reach_seen)
	assert_object(RangedAim.target(a, [top])).is_same(top)


## 코앞의 적을 두고 멀리 쏘지 않는다 (등 뒤여도).
func test_close_foe_before_far_ones() -> void:
	var rig: Array = await _seen_rig()
	var a: AutoAttack = rig[0]
	var v: Rect2 = rig[1]
	var close := _foe(Vector2(0, 90))
	assert_object(RangedAim.target(a, [_foe(Vector2(0, v.position.y + 10.0)), _foe(Vector2(v.end.x + 60.0, 0)), close])).is_same(close)


## 싸우러 오지 않는 것은 안 보이면 안 친다: 박힌 대장, 솟는 중, 무적 틈, 필살을 모으느라 선 대장.
func test_unseen_foe_that_is_not_coming_is_left_alone() -> void:
	var rig: Array = await _seen_rig()
	var a: AutoAttack = rig[0]
	var v: Rect2 = rig[1]
	var at := Vector2(v.end.x + 80.0, 0)
	var fixed := _foe(at, func(d: EnemyData) -> void:
		d.is_boss = true
		d.move_speed = 0.0)
	var rising := _foe(at)
	rising.set_meta(SpawnEntry.RISE_META, 0.5)
	var safe := _foe(at)
	safe.phase_invuln = 1.0
	var gathering := _foe(at, func(d: EnemyData) -> void: d.is_boss = true)
	gathering.set_meta(BossBreakCheck.UNTIL, EnemyAttack.now_sec() + 5.0)
	var ring := _foe(at)  # 이미 자리를 잡은 제자리 대형
	var hold := FormationData.new()
	hold.move = FormationData.Move.HOLD
	ring.formation = FormationBrain.new(hold, null, at, Vector2.LEFT)
	ring.formation._held = true
	for e in [fixed, rising, safe, gathering, ring]:
		assert_object(RangedAim.target(a, [e])).is_null()
	assert_object(RangedAim.target(a, [_foe(at, func(d: EnemyData) -> void: d.is_boss = true)])).is_not_null()  # 다가오는 대장은 친다


## 치던 적이 화면 끝을 살짝 넘나들어도 다른 적으로 튀지 않는다.
func test_foe_on_the_edge_keeps_the_aim() -> void:
	var rig: Array = await _seen_rig()
	var a: AutoAttack = rig[0]
	var v: Rect2 = rig[1]
	var edge := _foe(Vector2(v.end.x - 5.0, 0))
	var other := _foe(Vector2(0, v.position.y + 20.0))
	a.keep.commit(a.player, a.data, edge)
	for x in [-5.0, 15.0, -5.0, 25.0]:
		edge.global_position.x = v.end.x + x
		assert_object(RangedAim.target(a, [edge, other])).is_same(edge)


## 큰 적이 화면 밖으로 살짝 나갔을 때는 코앞의 보이는 적이 먼저.
func test_close_foe_before_big_one_past_the_edge() -> void:
	var rig: Array = await _seen_rig()
	var a: AutoAttack = rig[0]
	var v: Rect2 = rig[1]
	var boss := _foe(Vector2(v.end.x + 15.0, 0), func(d: EnemyData) -> void: d.is_boss = true)
	a.keep.commit(a.player, a.data, boss)
	assert_object(RangedAim.target(a, [boss, _foe(Vector2(0, -300))])).is_same(boss)
	var close := _foe(Vector2(0, 90))
	assert_object(RangedAim.target(a, [boss, close])).is_same(close)


## 기술의 겨누기는 그대로: 화면 밖 적은 고르지 않는다.
func test_skills_still_need_a_seen_foe() -> void:
	var rig: Array = await _seen_rig()
	var a: AutoAttack = rig[0]
	var v: Rect2 = rig[1]
	var boss := _foe(Vector2(v.end.x + 80.0, 0), func(d: EnemyData) -> void: d.is_boss = true)
	a.keep.commit(a.player, a.data, boss)
	assert_object(a.keep.held(a.player, a.data)).is_null()
	assert_bool(AimKeep.nobody_seen(a.player, a.data, [boss])).is_true()
	assert_float(SEJONG.attack.ranged_range).is_equal(600.0)
