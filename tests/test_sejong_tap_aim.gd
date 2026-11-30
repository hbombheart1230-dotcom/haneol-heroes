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


func test_auto_attack_still_ignores_far_enemy() -> void:
	assert_array(_released_shots(Vector2(-800, 0), false)).is_empty()
