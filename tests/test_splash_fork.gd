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
	for i in ceili(0.12 * Engine.physics_ticks_per_second):  # 갈래는 물리 틱으로 센다: 화면 시간 타이머는 앞 프레임이 길면 틱보다 먼저 끝난다
		await get_tree().physics_frame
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


## 번지는 글자 패 (32): 한 장마다 갈래 +1, 번짐 1.05배 (떼 피해가 31의 1.35배 안). 석 장이면 다섯 적에게 튄다.
func test_the_spread_card_adds_a_fork_each() -> void:
	var sj: HeroData = load("res://data/heroes/sejong.tres")
	var card: UpgradeDef = sj.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"letters_splash")[0]
	assert_int(card.max_stacks).is_equal(3)
	var d := sj.attack.duplicate() as BasicAttackData
	d.ranged_splash_fork_gap = 0.0
	var hit := _enemy(Vector2.ZERO)
	for i in 8:
		_enemy(Vector2.from_angle(i * 0.7) * (70.0 + 6.0 * i))
	for n in 4:
		assert_int(d.ranged_splash_forks).is_equal(2 + n)
		assert_float(d.ranged_splash_radius).is_equal_approx(130.0 * pow(1.05, n), 0.01)
		assert_int(SplashFork.run(get_tree(), hit, Vector2.ZERO, d, 1, d.ranged_splash_radius, d.ranged_splash_ring)).is_equal(2 + n)
		for m: StatMod in card.mods:
			assert_str(String(m.target)).is_equal("attack")
			d.set(m.property, m.apply_to(d.get(m.property)))


## 튈 적은 화면에 보이는 적 가운데서만 고른다.
func test_forks_pick_only_foes_on_screen() -> void:
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	var edge := CameraView.rect(get_viewport()).end.x
	var hit := _enemy(Vector2(edge - 60.0, 0))
	var inside := _enemy(Vector2(edge - 160.0, 0))
	var out := _enemy(Vector2(edge + 60.0, 0))
	assert_bool(StrongestFoe.seen(out)).is_false()
	assert_array(SplashFork.pick(get_tree(), hit, hit.global_position, 130.0, 5)).contains_exactly([inside])
