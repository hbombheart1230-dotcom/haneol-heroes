extends GdUnitTestSuite
## 겨눌 적이 없을 때 평타 (사용자 12-23 "사정거리에 적이 없으면 엄한 데다 쏴", 세종):
##   자동 = 안 나감. 손 탭 = 화면 안 가장 가까운 적 쪽, 아무도 없으면 걷는 쪽(서 있으면 보는 쪽)으로 꼭 나감.
##   땅속에 숨은 몸·화면에 안 보이는 적은 겨누지 않는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const HEROES := ["yi_sun_sin", "gwanggaeto", "shin_saimdang", "sejong"]

var shots: Array[Vector2] = []
var winds: Array[Vector2] = []


func after_test() -> void:
	EnemyAttack.active_windups = 0
	for c in get_children():
		if c is Projectile:
			remove_child(c)
			c.free()


func _attack(id: String, facing := Vector2.RIGHT, at := Vector2.ZERO) -> AutoAttack:
	shots = []
	winds = []
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/%s.tres" % id) as HeroData
	add_child(p)
	p.set_physics_process(false)
	p.global_position = at
	p.facing = facing
	var a: AutoAttack = auto_free(AutoAttack.new())
	a.player = p
	a.data = p.hero.attack
	a.projectile_scene = PROJECTILE_SCENE
	a.projectile_parent = self
	add_child(a)
	a.set_physics_process(false)
	a.projectile_fired.connect(func(pr: Projectile) -> void: shots.append(pr.direction))
	a.ranged_windup.connect(func(d: Vector2) -> void: winds.append(d))
	a.melee_windup.connect(func(d: Vector2) -> void: winds.append(d))
	return a


func _enemy(at: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	return e


func _run(a: AutoAttack, list: Array) -> void:
	for i in 60:
		a.tick(1.0 / 60.0, list)


func test_auto_never_fires_without_a_target() -> void:
	for id: String in HEROES:
		var a := _attack(id)
		_run(a, [])
		assert_array(winds).override_failure_message(id).is_empty()
		assert_array(shots).override_failure_message(id).is_empty()


## 네 영웅 모두 탭은 무언가를 한다: 근접은 보는 쪽으로 휘두르고, 세종은 글자가 나간다 (예전: 던지는 동작만, 글자 0발).
func test_tap_without_target_goes_where_the_hero_faces() -> void:
	for id: String in HEROES:
		var a := _attack(id, Vector2.LEFT)
		a.manual_strike(1, a.player.hero.kit.ranged_taps, [])
		_run(a, [])
		assert_int(winds.size()).override_failure_message(id).is_equal(1)
		assert_float(winds[0].x).override_failure_message(id).is_less(-0.99)
	assert_int(shots.size()).is_equal(1)  # 마지막 = 세종
	assert_float(shots[0].x).is_less(-0.99)


## 앞서 던지며 몸이 왼쪽에 붙잡혀 있어도, 걷고 있으면 걷는 쪽으로.
func test_tap_without_target_follows_the_walk_not_the_old_aim() -> void:
	var a := _attack("sejong")
	ThrowHold.face(a.player, Vector2.LEFT, 0.3)
	a.player.set_move_input(Vector2.DOWN)
	a.manual_strike(1, true, [])
	_run(a, [])
	assert_float(winds[0].y).is_greater(0.99)
	assert_int(shots.size()).is_equal(1)
	assert_float(shots[0].y).is_greater(0.99)


## 겨눈 적 없는 한 발은 걸음을 거꾸로 밀지 않는다 (걷는 쪽으로 쏘니 반동 = 뒤). 겨눈 한 발의 반동은 그대로.
func test_tap_without_target_does_not_push_the_walk_back() -> void:
	for foes: Array in [[], [_enemy(Vector2(0, 400))]]:
		var a := _attack("sejong")
		a.player.set_move_input(Vector2.DOWN)
		a.manual_strike(1, true, foes)
		for i in 60:
			if shots.is_empty():
				a.tick(1.0 / 60.0, foes)
		assert_int(shots.size()).is_equal(1)
		assert_bool(a.player._recoil_left > 0.0).is_equal(not foes.is_empty())


## 사거리(600) 밖이면 화면 안 가장 가까운 적: 뒤 700이 앞 1000보다 먼저 (예전엔 앞쪽 우선 벌점으로 먼 앞 적).
func test_tap_out_of_range_goes_to_the_nearest() -> void:
	var a := _attack("sejong")
	var list := [_enemy(Vector2(-700, 0)), _enemy(Vector2(1000, 0))]
	a.manual_strike(1, true, list)
	_run(a, list)
	assert_int(shots.size()).is_equal(1)
	assert_float(shots[0].x).is_less(-0.9)


## 땅속·뛴 몸(EnemyLeap)은 맞지 않는 빈 땅: 어느 영웅의 자동 평타도 겨누지 않고, 옆의 보이는 적을 겨눈다.
func test_hidden_body_is_not_a_target() -> void:
	for id: String in HEROES:
		var a := _attack(id)
		var e := _enemy(Vector2(60, 0))
		var s := EnemyLeap.new()
		s.name = String(EnemyLeap.NODE)
		s.enemy = e
		e.add_child(s)
		assert_bool(EnemyLeap.is_hidden(e)).is_true()
		_run(a, [e])
		assert_array(winds).override_failure_message(id).is_empty()
		var seen := _enemy(Vector2(0, 70))
		assert_object(RangedAim.target(a, [e, seen])).override_failure_message(id).is_same(seen)


## 화면 바로 밖(사거리 안) 적: 보이지 않으니 세종 자동 평타가 나가지 않고, 화면 안으로 들어오면 나간다.
func test_auto_ignores_an_enemy_just_off_screen() -> void:
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	await get_tree().process_frame
	var v := CameraView.settled_rect(get_viewport())
	var a := _attack("sejong", Vector2.RIGHT, Vector2(v.end.x - 200.0, v.get_center().y))
	var e := _enemy(Vector2(v.end.x + 25.0, v.get_center().y))
	_run(a, [e])
	assert_array(winds).is_empty()
	e.global_position.x = v.end.x - 25.0
	_run(a, [e])
	assert_int(shots.size()).is_greater(0)
