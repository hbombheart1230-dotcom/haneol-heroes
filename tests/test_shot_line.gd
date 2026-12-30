extends GdUnitTestSuite
## 활·총 탄이 예고 줄 위로 나는지 (39, ShotLine): 붉은 줄 위에 서면 맞고 띠 밖이면 안 맞는다. 그림은 무기 끝에서 줄로 합류하고,
## 맞는 순간에는 판정과 5px 안. 무기 끝이 옆으로 가장 크게 벗어난 자세(±70px)로 여덟 방향 모두 잰다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const GUNNER := preload("res://data/enemies/waegun_gunner.tres")
const DT := 1.0 / 60.0
const TIPS: Array[Vector2] = [Vector2(0, -70), Vector2(50, -60), Vector2(-50, -60), Vector2(70, 0), Vector2(20, 40)]

## 진짜 step()으로 나는 탄. 영웅 맞히기만 세고 넘긴다 (잇달아 맞는 시험이라 맞은 뒤 무적에 걸리지 않게).
class Shot extends EnemyArrow:
	var hits := 0

	func _hit(_t: Player) -> bool:
		hits += 1
		return true


const SHIELD := preload("res://data/enemies/silla_boss_shield.tres")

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


## 탄 하나를 from에서 날려 [맞음, 닿은 때 그림 어긋남, 태어난 거리]. 영웅은 줄 위 dist에서 옆으로 side, run으로 걷는다.
func _fly(dir: Vector2, tip: Vector2, dist: float, side: float, run := Vector2.ZERO, from := Vector2.ZERO) -> Array:
	player.global_position = from + dir * dist + dir.orthogonal() * side
	var a := Shot.new()
	a.direction = dir
	a.setup(player, from, GUNNER.attack)
	a.start_on_line(from + tip)
	a.set_physics_process(false)
	sp.add_child(a)
	var born := a.global_position - from
	if a._join > 0.0:
		assert_vector(born + a.aside()).is_equal_approx(tip, Vector2.ONE * 0.01)  # 그림은 무기 끝에서
	assert_float(absf(born.dot(dir.orthogonal()))).is_less(0.01)  # 줄 위에서 난다
	for i in 200:
		player.global_position += run * DT
		if a.step(DT):
			break
	var out := [a.hits > 0, a.aside().length(), born.dot(dir)]
	a.free()
	return out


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


## 영웅이 쏘는 적에게 마주 달려들어도 (가장 빠른 걸음 400) 맞는 순간 그림은 판정 5px 안. 적이 원점이 아닌 자리에서도.
func test_picture_is_on_the_hit_when_the_hero_runs_in() -> void:
	for i in 8:
		var dir := Vector2.from_angle(i * PI / 4.0)
		for tip in TIPS:
			for dist: float in [60.0, 72.0, 90.0, 130.0, 200.0, 400.0]:
				var r := _fly(dir, tip, dist, 0.0, dir * -400.0, Vector2(130, -90))
				assert_bool(r[0]).is_true()
				assert_float(r[1]).override_failure_message("달려들 때 그림이 어긋남 %d %s %.0f" % [i, tip, dist]).is_less_equal(5.0)


## 엄폐물은 줄 위에 있어야 막는다. 무기 높이(줄에서 120px 위)에 있는 것은 못 막는다.
func test_cover_counts_on_the_line() -> void:
	var w: Enemy = sp.spawn_at(SHIELD, Vector2(150, 0))
	w.set_physics_process(false)
	w.global_position = Vector2(150, 0)
	assert_bool(_fly(Vector2.RIGHT, Vector2(20, -60), 320.0, 0.0)[0]).is_false()
	w.global_position = Vector2(150, -120)
	assert_bool(_fly(Vector2.RIGHT, Vector2(20, -60), 320.0, 0.0)[0]).is_true()


## 옆으로 비킨 영웅은 이 줄의 탄을 앞당겨 막지 않고, 겹쳐 선 영웅은 지나쳐 태어나지 않는다.
func test_gap_only_counts_a_hero_on_this_line() -> void:
	for c: Array in [[Vector2(20, 250), INF], [Vector2(-60, 0), INF], [Vector2(-5, 0), 0.0], [Vector2(90, 20), 90.0]]:
		player.global_position = c[0]
		assert_float(ShotLine.gap(Vector2.ZERO, Vector2.RIGHT, player, 36.0)).is_equal(c[1])
	assert_float(ShotLine.gap(Vector2.ZERO, Vector2.RIGHT, null, 36.0)).is_equal(INF)
	assert_bool(_fly(Vector2.RIGHT, Vector2(50, -60), -5.0, 0.0)[0]).is_true()


func test_ahead_and_join_limits() -> void:
	assert_float(ShotLine.ahead(Vector2.ZERO, Vector2.RIGHT, Vector2(50, -60), 270.0, 36.0, 8.0)).is_equal(50.0)
	assert_float(ShotLine.ahead(Vector2.ZERO, Vector2.RIGHT, Vector2(-80, 0), 270.0, 36.0, 8.0)).is_equal(0.0)  # 뒤로는 발밑까지만
	assert_float(ShotLine.ahead(Vector2.ZERO, Vector2.RIGHT, Vector2(50, 0), 60.0, 36.0, 8.0)).is_equal(16.0)  # 바짝 붙은 영웅 앞
	assert_float(ShotLine.ahead(Vector2.ZERO, Vector2.RIGHT, Vector2(50, 0), 20.0, 36.0, 8.0)).is_equal(0.0)
	assert_float(ShotLine.ahead(Vector2.ZERO, Vector2.RIGHT, Vector2(50, 0), INF, 36.0, 8.0)).is_equal(50.0)
	assert_float(ShotLine.join(INF, 36.0, 100.0)).is_equal(100.0)
	assert_float(ShotLine.join(120.0, 36.0, 100.0)).is_equal(42.0)
	assert_float(ShotLine.join(44.0, 36.0, 100.0)).is_equal(4.0)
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


## 합류하는 동안 그림은 가는 쪽으로 기운다 (무기 끝이 줄보다 위면 아래로), 줄에 붙으면 곧다.
func test_picture_tilts_toward_the_line() -> void:
	player.global_position = Vector2(-400, 0)
	for up: float in [-60.0, 60.0]:
		var a: EnemyArrow = auto_free(EnemyArrow.new())
		a.direction = Vector2.LEFT
		a.setup(player, Vector2.ZERO, GUNNER.attack)
		a.start_on_line(Vector2(-40, up))
		var way := a.direction.rotated(a.tilt())
		assert_float(signf(way.y)).is_equal(-signf(up))
		assert_float(absf(a.tilt())).is_less_equal(deg_to_rad(25.0) + 0.001)
		a.traveled = 100.0
		assert_float(a.tilt()).is_equal(0.0)


## 보통의 줄 쏘기만 겨눔이 조금 길다 (줄 위에 서면 꼭 맞게 된 만큼 빠져나올 틈). 어려움·지옥, 다른 공격, 포물선은 그대로.
func test_normal_shots_aim_a_little_longer() -> void:
	var d := TellShowData.get_default()
	var a := GUNNER.attack
	assert_float(d.windup_for(a, 0) - a.windup).is_between(0.05, 0.15)
	assert_float(d.windup_for(a, 1)).is_equal(a.windup)
	assert_float(d.windup_for(a, 2)).is_equal(a.windup)
	var slam := a.duplicate() as EnemyAttackData
	slam.kind = EnemyAttackData.Kind.SLAM
	assert_float(d.windup_for(slam, 0)).is_equal(slam.windup)
