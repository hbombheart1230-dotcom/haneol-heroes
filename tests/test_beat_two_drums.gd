extends GdUnitTestSuite
## 북잡이 둘 (BeatBuff): 늦게 깨어나거나 쓰러진 북잡이는 다른 북이 준 빨라짐을 거두지 않는다 (12-27 코드 검토 12).

const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const DRUMMER := preload("res://data/enemies/waegun_drummer.tres")

var sp: EnemySpawner
var now := 100.0
var d: TroopMoraleData
var aura: EnemyAuraData
var first: Enemy
var second: Enemy
var man: Enemy


func before_test() -> void:
	BossSim.reset_globals()
	AttackTokens.clear()
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	d = TroopFlinch.data()
	d.only_calls = false  # 여기서는 부를 무리 없이 박자만 본다 (부르는 북은 test_beat_call·test_drum_sit)
	var player: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	first = _spawn(DRUMMER, Vector2(300, 0))
	second = _spawn(DRUMMER, Vector2(-300, 0))
	man = _spawn(SOLDIER, Vector2(0, -120))
	aura = first.data.aura.duplicate()
	aura.radius = 2000.0
	for e: Enemy in [first, second]:
		e.set_meta(BeatBuff.META, [BeatBuff.Phase.REST, now, [], 0, false, []])


func after_test() -> void:
	d.only_calls = true
	await get_tree().process_frame
	for c in sp.get_children():
		c.free()
	AttackTokens.clear()
	BossSim.reset_globals()


func _spawn(data: EnemyData, at: Vector2) -> Enemy:
	var e := sp.spawn_at(data, at)
	e.set_physics_process(false)
	return e


func _rush(e: Enemy) -> void:
	BeatBuff.tick(e, aura)
	now += d.cue_time + 0.01
	BeatBuff.tick(e, aura)
	assert_int(int(e.get_meta(BeatBuff.META)[0])).is_equal(BeatBuff.Phase.RUSH)
	assert_float(man.speed_scale()).is_equal_approx(d.rush_mult, 0.001)


## 첫 북이 몰아치다 얼어붙은 사이 둘째 북이 몰아친다.
func _second_takes_over() -> void:
	_rush(first)
	now += d.rush_time + 0.2  # 첫 북은 멈춰 있어 틱이 없다
	man._boost_left = 0.0  # 첫 북의 빨라짐은 제때 끝났다
	_rush(second)


func test_a_drum_that_wakes_late_leaves_the_other_rush_alone() -> void:
	_second_takes_over()
	BeatBuff.tick(first, aura)  # 풀렸다
	assert_int(int(first.get_meta(BeatBuff.META)[0])).is_equal(BeatBuff.Phase.REST)
	assert_float(man.speed_scale()).is_equal_approx(d.rush_mult, 0.001)


func test_a_frozen_drum_that_dies_leaves_the_other_rush_alone() -> void:
	_second_takes_over()
	first.health.kill()
	assert_float(man.speed_scale()).is_equal_approx(d.rush_mult, 0.001)


## 제 몰아침은 그대로 끊긴다.
func test_its_own_rush_still_ends_with_it() -> void:
	_rush(first)
	first.health.kill()
	assert_float(man.speed_scale()).is_equal(1.0)
