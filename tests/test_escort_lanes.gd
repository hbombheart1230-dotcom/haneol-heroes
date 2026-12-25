extends GdUnitTestSuite
## 대장과 호위 (BossEscort)와 졸병 줄 (GruntSquads)이 겹치는 자리. 규칙: 호위가 줄보다 먼저 — 호위는 줄에 서지도, 줄을 기다리지도, 차례를 쓰지도 않는다.

const ESCORTS := "res://data/combat/escort/"
const ENEMIES := "res://data/enemies/"
const HERO := Vector2(1000, 1000)


func before_test() -> void:
	AttackTokens.clear()


func after_test() -> void:
	AttackTokens.clear()


func _enemy(path: String, at: Vector2, p: Player) -> Enemy:
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.data = load(path)
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	e.target = p
	return e


## 호위로 뽑히는 적은 모두 줄 밖이다. 졸병이 줄을 다 채우고 있어도 멈추지 않는다.
func test_no_escort_ever_stands_in_a_line() -> void:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	p.global_position = HERO
	for i in 8:
		var g := _enemy(ENEMIES + "chaser.tres", HERO + Vector2(260, 0).rotated(0.3 * i), p)
		EnemySteer.sense(g)
		assert_object(GruntSquads.squad_of(g.brain.id)).is_not_null()
	var seen := {}
	for f in DirAccess.get_files_at(ESCORTS):
		var d := load(ESCORTS + f.trim_suffix(".remap")) as BossEscortData
		if d == null or seen.has(d.id):
			continue
		seen[d.id] = true
		var e := _enemy(ENEMIES + String(d.id) + ".tres", HERO + Vector2(-200, 0), p)
		assert_str(String(e.data.id)).is_equal(String(d.id))
		for k in 2:
			EnemySteer.sense(e)
			if e.brain.melee:
				e.brain.steer(Vector2.RIGHT, 200.0)
		assert_object(GruntSquads.squad_of(e.brain.id)).override_failure_message(String(d.id)).is_null()
		assert_bool(e.brain.squad_holds()).override_failure_message(String(d.id)).is_false()
	assert_int(seen.size()).is_greater_equal(9)
