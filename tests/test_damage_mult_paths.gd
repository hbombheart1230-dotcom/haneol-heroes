extends GdUnitTestSuite
## 받는 피해 배율의 짧은 길(EnemyDamage.plain_mult)은 모두 셈하는 길(full_mult)과 값·글자 깃발이 같다 (S20 무리 걸음 비용, 40).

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
	HeroGrowth.run_damage_mult = 1.0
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
			HeroGrowth.run_damage_mult = [1.0, 1.16, 1.07][i % 3]  # 성장 배율이 켜져도 끝자리까지 같게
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
