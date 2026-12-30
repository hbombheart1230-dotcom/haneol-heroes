extends GdUnitTestSuite
## 활·총 탄이 예고 줄 위로 나는지 (39, ShotLine): 붉은 줄 위에 서면 맞고 띠 밖이면 안 맞는다. 그림은 무기 끝에서 줄로 합류하고,
## 맞는 순간에는 판정과 5px 안. 무기 끝이 옆으로 가장 크게 벗어난 자세(±70px)로 여덟 방향 모두 잰다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const GUNNER := preload("res://data/enemies/waegun_gunner.tres")
const DT := 1.0 / 60.0
const TIPS: Array[Vector2] = [Vector2(0, -70), Vector2(50, -60), Vector2(-50, -60), Vector2(70, 0), Vector2(20, 40)]

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0


## 탄 하나를 날려 [맞음, 닿은 때 그림 어긋남, 태어난 거리]. 영웅은 줄 위 dist에서 옆으로 side.
func _fly(dir: Vector2, tip: Vector2, dist: float, side: float) -> Array:
	player.global_position = dir * dist + dir.orthogonal() * side
	var a: EnemyArrow = EnemyArrow.new()
	a.direction = dir
	a.setup(player, Vector2.ZERO, GUNNER.attack)
	a.start_on_line(tip)
	a.set_physics_process(false)
	sp.add_child(a)
	var born := a.global_position
	assert_vector(born + a.aside()).is_equal_approx(tip if a._join > 0.0 else born, Vector2.ONE * 0.01)  # 그림은 무기 끝에서
	var hit := false
	var far := 0.0
	for i in 200:
		a.global_position += dir * a.speed * DT
		a.traveled += a.speed * DT
		if a.global_position.distance_to(player.global_position) <= a.radius + a.player_radius:
			hit = true
			far = a.aside().length()
			break
	assert_float(absf(born.dot(dir.orthogonal()))).is_less(0.01)  # 줄 위에서 난다
	a.free()
	return [hit, far, born.dot(dir)]


func test_on_the_line_hits_and_beside_the_band_misses() -> void:
	var band := GUNNER.attack.projectile_radius + RangedTelegraphData.default().band_hero_radius
	for i in 8:
		var dir := Vector2.from_angle(i * PI / 4.0)
		for tip in TIPS:
			for dist: float in [60.0, 270.0, 500.0]:
				var on := _fly(dir, tip, dist, 0.0)
				assert_bool(on[0]).override_failure_message("줄 위에서 안 맞음 %d %s %.0f" % [i, tip, dist]).is_true()
				assert_float(on[1]).override_failure_message("맞을 때 그림이 어긋남 %d %s %.0f" % [i, tip, dist]).is_less_equal(5.0)
				assert_float(on[2]).is_less(dist)  # 영웅을 지나쳐 태어나지 않는다
				for side: float in [band + 6.0, -band - 6.0]:
					assert_bool(_fly(dir, tip, dist, side)[0]).override_failure_message("띠 밖에서 맞음 %d %s %.0f %.0f" % [i, tip, dist, side]).is_false()


func test_ahead_and_join_limits() -> void:
	assert_float(ShotLine.ahead(Vector2.ZERO, Vector2.RIGHT, Vector2(50, -60), 270.0, 36.0, 8.0)).is_equal(50.0)
	assert_float(ShotLine.ahead(Vector2.ZERO, Vector2.RIGHT, Vector2(-80, 0), 270.0, 36.0, 8.0)).is_equal(0.0)  # 뒤로는 발밑까지만
	assert_float(ShotLine.ahead(Vector2.ZERO, Vector2.RIGHT, Vector2(50, 0), 60.0, 36.0, 8.0)).is_equal(16.0)  # 바짝 붙은 영웅 앞
	assert_float(ShotLine.ahead(Vector2.ZERO, Vector2.RIGHT, Vector2(50, 0), 20.0, 36.0, 8.0)).is_equal(0.0)
	assert_float(ShotLine.ahead(Vector2.ZERO, Vector2.RIGHT, Vector2(50, 0), INF, 36.0, 8.0)).is_equal(50.0)
	assert_float(ShotLine.join(500.0, 36.0, 100.0)).is_equal(100.0)
	assert_float(ShotLine.join(120.0, 36.0, 100.0)).is_equal(60.0)
	assert_float(ShotLine.join(44.0, 36.0, 100.0)).is_equal(8.0)
	assert_float(ShotLine.join(20.0, 36.0, 100.0)).is_equal(0.0)
	assert_float(ShotLine.off(0.0, 100.0)).is_equal(1.0)
	assert_float(ShotLine.off(100.0, 100.0)).is_equal(0.0)


## 실제 쏘기: 부채는 발마다 제 줄 위, 꽂히는 탄은 쏠 때 영웅 자리, 끝까지 거리는 예고 줄 끝 그대로.
func test_fire_puts_every_shot_on_its_own_line() -> void:
	for i in 8:
		player.global_position = Vector2.from_angle(i * PI / 4.0) * 270.0
		var e: Enemy = sp.spawn_at(GUNNER, Vector2.ZERO)
		e.set_physics_process(false)
		e.global_position = Vector2.ZERO
		var d := e.attack.data.duplicate() as EnemyAttackData
		d.shot_count = 3
		d.shot_spread = 15.0
		d.stick_on_miss = true
		e.attack.data = d
		e.target = player
		e.attack.aim_dir = player.global_position.normalized()
		EnemyActions.fire_arrow(e)
		var shots := sp.get_children().filter(func(c: Node) -> bool: return c is EnemyArrow)
		assert_int(shots.size()).is_equal(3)
		for a: EnemyArrow in shots:
			assert_float(absf(a.global_position.dot(a.direction.orthogonal()))).is_less(0.01)
			assert_float(a.max_range + a.global_position.length()).is_equal_approx(d.projectile_range, 0.1)
		var mid := shots[1] as EnemyArrow
		assert_vector(mid.global_position + mid.direction * mid.stick_at).is_equal_approx(player.global_position, Vector2.ONE * 0.5)
		for a: EnemyArrow in shots:
			a.free()
		e.free()


## 그림자는 줄 위(판정), 탄 그림은 합류하는 동안만 옮겨진다.
func test_picture_joins_smoothly() -> void:
	player.global_position = Vector2(400, 0)
	var a: EnemyArrow = auto_free(EnemyArrow.new())
	a.setup(player, Vector2.ZERO, GUNNER.attack)
	a.direction = Vector2.RIGHT
	a.start_on_line(Vector2(40, -60))
	var last := a.aside().length()
	assert_float(last).is_equal_approx(60.0, 0.01)
	for i in 20:
		a.traveled += 5.0
		var now := a.aside().length()
		assert_float(now).is_less_equal(last)
		assert_float(last - now).is_less(7.0)  # 한 번에 튀지 않게
		last = now
	assert_float(last).is_equal(0.0)
