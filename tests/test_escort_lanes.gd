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


## 대장이 그로기인 동안 (영웅의 보상) 호위도, 광폭이 하나 더 부른 같은 정예도 기다리고, 이어 노리기도 이들을 고르지 않는다. 끝나면 다시 고른다.
func test_nobody_spends_the_escort_during_groggy() -> void:
	BossSim.reset_globals()
	var now := [100.0]
	EnemyAttack.clock = func() -> float: return now[0]
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	p.global_position = Vector2(0, 100)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = p
	sp.horde_enabled = false
	sp.difficulty_mode = 1
	add_child(sp)
	sp.set_physics_process(false)
	var st := load("res://data/stages/manchuria_395.tres") as StageTheme
	sp.elite_data = st.elite
	var b := sp.spawn_at(BossModePick.apply(st.boss), Vector2.ZERO)
	var d := BossEscort.data_of(b)
	var pair: Array[Enemy] = []
	for at: Vector2 in [Vector2(180, 100), Vector2(-180, 100)]:
		pair.append(sp.spawn_at(load(ENEMIES + String(d.id) + ".tres"), at))
	for e: Enemy in [b] + pair:
		e.set_physics_process(false)
		e.difficulty_mode = 1
		e.phase_invuln = 0.0
		e.attack.cancel()
		e.attack.hold_left = 0.0
		e.attack._cooldown = 0.0
	for e in pair:
		e.set_meta(BossFrenzyRoar.SUMMONED, true)
	var reads := LandingRead.attach(sp)
	reads.set_physics_process(false)
	for e in pair:
		assert_bool(reads.can_read(e)).is_true()
	var foes := FoePairs.attach(sp)  # 협공의 외침부터 짝의 공격까지는 호위도 끼지 않는다
	foes.set_physics_process(false)
	assert_bool(BossEscort._free(pair[0], sp, d)).is_true()
	foes.step = FoePairs.Step.CALL
	assert_bool(BossEscort._free(pair[0], sp, d)).is_false()
	foes.step = FoePairs.Step.REST
	b.set_meta(BossBreak.UNTIL, now[0] + 1.0)
	BossEscort.tick(b, sp)
	for e in pair:
		assert_float(e.attack._cooldown).is_greater_equal(0.2)
		assert_bool(reads.can_read(e)).is_false()
	now[0] += 1.2
	for e in pair:
		assert_bool(reads.can_read(e)).is_true()
	EnemyAttack.clock = Callable()
	BossSim.reset_globals()
