extends GdUnitTestSuite
## 물결마다 왜 협공을 안 외쳤나 세는 도구 (PairTally [pair-why], 메인 12-25).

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


## 외침이 어떻게 끝났는지 (메인 12-26): 끝까지·쓰러짐·미뤄짐·휘청.
func test_the_tally_tells_how_each_shout_ended() -> void:
	for how: String in ["done", "dead", "late", "stun"]:
		before_test()
		var a := _foe(Vector2(0, -160))
		var b := _foe(Vector2(300, 60))
		pairs.only = FoePairMoveData.Kind.PINCER
		_run(pairs.data.first_wait + 0.4)
		assert_int(tally.ends.size()).override_failure_message(how).is_equal(1)
		match how:
			"done": pairs.finish()
			"dead": b.health.kill()
			"late": pairs.delay()
			"stun":
				a._stun_left = 5.0
				pairs.break_by_hero()
		_run(0.1)
		var r: Dictionary = tally.ended()[0]
		assert_str(r.end).is_equal(how)
		assert_int(r.hits).is_equal(0)


## 깨진 까닭: 방패를 돌아감 · 밀침 · 셋째를 때려서 끊음 (끝난 뒤에는 pairs.move가 비어 있다).
func test_the_tally_names_why_the_shield_broke() -> void:
	var a := _foe(Vector2(0, -160))
	var b := _foe(Vector2(300, 60))
	var m := pairs.data.moves[FoePairMoveData.Kind.SHIELD]
	var r := {"done": 0, "delayed": 0, "duo": [a, b], "beat": 1, "at": FoePairs.Step.AMBUSH, "move": m}
	pairs.spot = a.global_position
	assert_str(PairTally.end_of(pairs, r)).is_equal("around")
	pairs.spot += Vector2(m.push_px + 5.0, 0)
	assert_str(PairTally.end_of(pairs, r)).is_equal("push")
	r.beat = 3
	r.at = FoePairs.Step.THIRD
	assert_str(PairTally.end_of(pairs, r)).is_equal("cut")
