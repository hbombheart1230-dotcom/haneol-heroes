extends GdUnitTestSuite
## 받는 피해 배율의 짧은 길(EnemyDamage.plain_mult)은 모두 셈하는 길(full_mult)과 값·글자 깃발이 같다 (S20 무리 걸음 비용, 40).
## 갇힘 풀기를 미뤄 센 것(EnemyUnstick.step)은 잰 시간을 잃지 않는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DIR := "res://data/enemies"

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()


func test_short_path_gives_the_same_multiplier() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	var plain := 0
	var changed := 0
	for f in ResourceLoader.list_directory(DIR):
		var d := load(DIR.path_join(f)) as EnemyData if f.ends_with(".tres") else null
		if d == null or d.sprite_sheet == null:
			continue
		var e := sp.spawn_at(d, Vector2(300, 0))
		if e == null:
			continue
		e.set_physics_process(false)
		if e.brain == null or (e.brain.beh and e.brain.beh.front_guard_deg > 0.0):
			e.free()
			continue
		plain += 1
		for i in 24:
			player.global_position = e.global_position + Vector2.from_angle(rng.randf() * TAU) * (rng.randf() * 300.0 if i > 0 else 0.0)
			e.velocity = Vector2.from_angle(rng.randf() * TAU) * (rng.randf() * 200.0 if i % 3 > 0 else 0.0)
			e.phase_invuln = 0.5 if i % 11 == 10 else 0.0
			if e.attack:
				e.attack.state = [EnemyAttack.State.READY, EnemyAttack.State.WINDUP, EnemyAttack.State.RECOVER][rng.randi() % 3]
				e.attack.aim_dir = Vector2.from_angle(rng.randf() * TAU)
			if i % 7 == 6:
				e.set_meta(GiantOpening.LEFT, 1.0)
				e.set_meta(GiantOpening.MULT, 1.7)
			else:
				e.remove_meta(GiantOpening.LEFT)
			var want := EnemyDamage.full_mult(e)
			var flags := e._bonus
			e._bonus = -1
			var got := EnemyDamage.plain_mult(e)
			assert_float(got).override_failure_message("%s #%d: %s != %s" % [f, i, got, want]).is_equal(want)
			assert_int(e._bonus).override_failure_message("%s #%d 깃발" % [f, i]).is_equal(flags)
			changed += int(want != 1.0)
		e.free()
	assert_int(plain).is_greater(20)
	assert_int(changed).is_greater(100)  # 늘 1만 견준 것이 아님


func test_held_back_time_is_counted_later() -> void:
	var at := Vector2(860, -400)
	var a := sp.spawn_at(load("res://data/enemies/cc_mouse.tres") as EnemyData, at)
	a.set_physics_process(false)
	var want := Vector2(-a.move_speed, 0)
	a._detour_left = 0.4
	for i in 60:
		a.unstick.step(a, 0.02, want, i % 2 == 1)  # 두 걸음에 한 번만 셈
	assert_float(a.unstick._t).is_equal_approx(1.2, 0.001)
	a.unstick.step(a, 0.02, want, false)
	assert_float(a.unstick._t).is_equal_approx(1.2, 0.001)


## 옮길 때가 다 된 걸음은 늦은 틀의 둘째 걸음이라도 바로 센다: 미루면 그새 공격을 시작해 옮김이 취소된다.
func test_unstick_does_not_wait_when_it_is_due() -> void:
	var e := sp.spawn_at(load("res://data/enemies/cc_mouse.tres") as EnemyData, Vector2(300, 0))
	e.set_physics_process(false)
	var ai := Enemy.ai_data()
	var u := EnemyUnstick.new()
	u._t = ai.unstick_secs - 0.5
	u.step(e, 1.0 / 60.0, Vector2.ZERO, false)
	assert_float(u._owed).is_greater(0.0)  # 아직 멀었다: 모아 둔다
	u._t = ai.unstick_secs - 0.001
	u.step(e, 1.0 / 60.0, Vector2.ZERO, false)
	assert_float(u._owed).is_equal(0.0)  # 다 됐다: 이 걸음에 센다
	u = EnemyUnstick.new()
	u._pocket_t = minf(ai.pocket_secs, ai.unstick_secs) - 0.001
	u.step(e, 1.0 / 60.0, Vector2.ZERO, false)
	assert_float(u._owed).is_equal(0.0)
