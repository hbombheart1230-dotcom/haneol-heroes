extends GdUnitTestSuite
## 세종 문자탄 갈래 (SplashFork, 사용자 14.1): 맞은 적에서 가까운 적 forks명에게 사슬처럼 차례로 튄다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/jurchen_soldier.tres")
const PROJ := preload("res://scenes/projectile.tscn")


func after_test() -> void:
	Feedback.instance = null
	GameTime.reset()


func _enemy(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	return e


func test_pick_nearest_within_reach() -> void:
	var hit := _enemy(Vector2(0, 0))
	var far := _enemy(Vector2(120, 0))
	var near := _enemy(Vector2(50, 0))
	var mid := _enemy(Vector2(0, 90))
	_enemy(Vector2(400, 0))  # 반경 밖
	var got := SplashFork.pick(get_tree(), hit, hit.global_position, 130.0, 2)
	assert_array(got).contains_exactly([near, mid])
	assert_array(SplashFork.pick(get_tree(), hit, hit.global_position, 130.0, 5)).contains_exactly([near, mid, far])
	assert_array(SplashFork.pick(get_tree(), hit, hit.global_position, 130.0, 0)).is_empty()


func test_forks_hit_one_by_one_not_everyone() -> void:
	var sj: HeroData = load("res://data/heroes/sejong.tres")
	var d := sj.attack.duplicate() as BasicAttackData
	d.ranged_splash_fork_gap = 0.0  # 바로 (차례는 pick 순서)
	d.ranged_splash_ring = 0.0  # 갈래만 (둘레 번짐은 test_shortform_a)
	var hit := _enemy(Vector2(0, 0))
	var a := _enemy(Vector2(40, 0))
	var b := _enemy(Vector2(80, 0))
	var c := _enemy(Vector2(100, 20))
	var hp := [a.health.current, b.health.current, c.health.current]
	var pr: Projectile = PROJ.instantiate()
	pr.splash_radius = d.ranged_splash_radius
	pr.splash_damage = 5
	pr.splash_fork = d
	add_child(auto_free(pr))
	assert_int(pr.splash(hit)).is_equal(d.ranged_splash_forks)
	assert_int(a.health.current).is_equal(hp[0] - 5)
	assert_int(b.health.current).is_equal(hp[1] - 5)
	assert_int(c.health.current).is_equal(hp[2])  # 갈래 수(2)까지만


## 사라진 적에게 늦게 튀어도 오류 없이 건너뜀.
func test_late_fork_skips_freed_enemy() -> void:
	var sj: HeroData = load("res://data/heroes/sejong.tres")
	var d := sj.attack.duplicate() as BasicAttackData
	d.ranged_splash_fork_gap = 0.05
	d.ranged_splash_ring = 0.0
	var hit := _enemy(Vector2(0, 0))
	var a := _enemy(Vector2(40, 0))
	assert_int(SplashFork.run(get_tree(), hit, Vector2.ZERO, d, 5, 130.0)).is_equal(1)
	a.free()
	await await_millis(120)
	assert_bool(true).is_true()


## 목책처럼 자동 과녁이 아닌 적(EnemyData.auto_target = false)은 갈래가 건너뛴다 (시험판 15 Codex: 평타 갈래가 목책을 깎음).
func test_fork_skips_non_auto_target() -> void:
	if not "auto_target" in SOLDIER:
		return  # 칸이 아직 없는 가지 (목책 조각 들어오기 전)
	var sj: HeroData = load("res://data/heroes/sejong.tres")
	var d := sj.attack.duplicate() as BasicAttackData
	d.ranged_splash_fork_gap = 0.0
	d.ranged_splash_ring = 0.0
	var hit := _enemy(Vector2(0, 0))
	var wall := _enemy(Vector2(30, 0))
	var wd := SOLDIER.duplicate() as EnemyData
	wd.set("auto_target", false)
	wall.data = wd
	var a := _enemy(Vector2(70, 0))
	var wall_hp := wall.health.current
	var a_hp := a.health.current
	assert_array(SplashFork.pick(get_tree(), hit, hit.global_position, 130.0, 2)).not_contains([wall])
	var pr: Projectile = PROJ.instantiate()
	pr.splash_radius = d.ranged_splash_radius
	pr.splash_damage = 5
	pr.splash_fork = d
	add_child(auto_free(pr))
	pr.splash(hit)
	assert_int(wall.health.current).is_equal(wall_hp)
	assert_int(a.health.current).is_equal(a_hp - 5)
