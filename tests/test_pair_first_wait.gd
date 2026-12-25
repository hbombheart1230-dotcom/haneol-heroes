extends GdUnitTestSuite
## 첫 협공을 난이도대로 앞당기는 안 (FoePairData.first_waits, 메인 12-25: 꺼 둠)과 왜 안 외쳤나 세는 도구 (PairTally).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const CAPTAIN := preload("res://data/enemies/waegun_captain.tres")
const DT := 1.0 / 60.0

var player: Player
var sp: EnemySpawner
var pairs: FoePairs
var tally: PairTally


func before_test() -> void:
	BossSim.reset_globals()
	FoeHunt.stop()
	FoePairs.quick = false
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
	pairs = FoePairs.attach(sp)
	pairs.set_physics_process(false)
	tally = PairTally.new()


func after_test() -> void:
	FoePairs.quick = false
	FoeHunt.stop()
	BossSim.reset_globals()


func _foe(at: Vector2) -> Enemy:
	var e := sp.spawn_at(CAPTAIN, at)
	e.set_physics_process(false)
	return e


func _run(secs: float, wave: String = "w1") -> void:
	for i in roundi(secs / DT):
		tally.tick(pairs, wave, DT)
		pairs.tick(DT)


func test_off_by_default_every_level_waits_the_same() -> void:
	var d := FoePairs.table()
	assert_bool(d.quick_first).is_false()
	for level in 3:
		assert_float(d.first_for(level)).is_equal(d.first_wait)
	assert_float(d.first_for(0, true)).override_failure_message("보통은 켜도 그대로").is_equal(d.first_wait)
	assert_float(d.first_for(1, true)).is_equal(3.0)
	assert_float(d.first_for(2, true)).is_equal(2.0)


func test_a_quick_first_shout_only_in_the_story() -> void:
	pairs.level = 2
	var a := _foe(Vector2(0, -300))
	var b := _foe(Vector2(300, 60))
	pairs.pair(a, b)
	assert_float(pairs.left).is_equal(pairs.data.first_wait)
	FoePairs.quick = true
	pairs.pair(a, b)
	assert_float(pairs.left).is_equal(2.0)
	FoeHunt._active = true
	pairs.pair(a, b)
	assert_float(pairs.left).override_failure_message("적장 사냥은 그대로").is_equal(pairs.data.first_wait)


func test_the_tally_tells_why_a_wave_had_no_shout() -> void:
	_run(0.2, "w1")
	var a := _foe(Vector2(0, -300))
	_run(0.2, "w2")
	var b := _foe(Vector2(300, 60))
	_run(1.5, "w3")
	b.health.kill()
	_run(0.2, "w3")
	_foe(Vector2(300, 60))
	_run(pairs.data.first_wait + 0.5, "w4")
	var r := tally.report()
	assert_str(r.w1.why).is_equal("none")
	assert_str(r.w2.why).is_equal("one")
	assert_str(r.w3.why).is_equal("early")
	assert_float(r.w3.lives[0]).is_equal_approx(1.5, 0.15)
	assert_str(r.w4.why).is_equal("call")
	assert_float(r.w4.firsts[0]).is_equal_approx(pairs.data.first_wait, 0.2)
	assert_int(r.w4.calls).is_equal(1)
	assert_bool(r.w3.open).is_false()
	assert_bool(r.w4.open).is_true()
	assert_bool(is_instance_valid(a)).is_true()


func test_the_tally_names_the_gate_that_held_the_shout() -> void:
	_foe(Vector2(0, -900))
	_foe(Vector2(300, -900))
	_run(pairs.data.first_wait + 1.0)
	assert_str(tally.report().w1.why).override_failure_message("영웅이 멀어서").is_equal("gate_far")
	assert_str(PairTally.why({"calls": 0, "seen": 2, "most": 1, "gate": {}})).is_equal("apart")
	assert_str(PairTally.why({"calls": 0, "seen": 2, "most": 2, "gate": {"tell": 0.4, "boss": 9.0}})).is_equal("gate_boss")
