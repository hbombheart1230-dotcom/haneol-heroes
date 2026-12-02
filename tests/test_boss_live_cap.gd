extends GdUnitTestSuite
## 우두머리전 살아 있는 적 상한 (BossFeelData.live_cap, BossLiveCap, 메인 결정 2026-12-02): 전장 우두머리가 살아 있는 동안
## 우두머리·깃발을 뺀 적 + 나타나는 중인 자리가 상한에 닿으면 새 등장(spawn_at·예고)을 버린다. 우두머리가 죽거나 중간 우두머리면 상한 없음.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const COMMANDER := "res://data/enemies/waegun_commander.tres"
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	BossSim.reset_globals()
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
	BossSim.reset_globals()


func _boss(cap: int) -> EnemyData:
	var d := ResourceLoader.load(COMMANDER, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
	d.boss_feel = d.boss_feel.duplicate() as BossFeelData
	d.boss_feel.live_cap = cap
	d.boss_feel.intro_hold = 0.0
	return d


func _fill(n: int) -> int:
	var made := 0
	for i in n:
		if sp.spawn_at(SOLDIER, Vector2(i * 40.0, 200.0)):
			made += 1
	return made


func test_default_cap_is_the_test_cap() -> void:
	assert_int(BossFeelData.new().live_cap).is_equal(16)  # test_boss_balance_sim MINION_CAP과 같게


func test_spawns_stop_at_cap_while_boss_lives() -> void:
	sp.boss_data = _boss(3)
	var boss := sp.spawn_boss()
	assert_object(boss).is_not_null()
	assert_int(_fill(5)).is_equal(3)  # 우두머리는 세지 않는다
	assert_bool(BossLiveCap.full(sp)).is_true()
	sp.warn_spawn(SOLDIER, Vector2(0, 300))  # 상한이면 예고도 안 띄운다
	assert_int(sp._warnings).is_equal(0)
	boss.health.kill()
	assert_bool(BossLiveCap.full(sp)).is_false()  # 우두머리가 쓰러지면 상한 없음
	assert_int(_fill(2)).is_equal(2)


func test_warnings_count_toward_cap() -> void:
	sp.boss_data = _boss(3)
	sp.spawn_boss()
	_fill(2)
	sp.warn_spawn(SOLDIER, Vector2(0, 300))
	assert_int(sp._warnings).is_equal(1)
	assert_object(sp.spawn_at(SOLDIER, Vector2(0, 400))).is_null()  # 둘 + 나타나는 중 하나 = 3


func test_zero_cap_and_no_boss_are_uncapped() -> void:
	assert_int(_fill(5)).is_equal(5)  # 우두머리 전 (물결)
	sp.boss_data = _boss(0)
	sp.spawn_boss()
	assert_int(_fill(5)).is_equal(5)


func test_mid_boss_does_not_cap() -> void:
	sp.spawn_elite(Vector2(0, -200), _boss(2))  # 중간 우두머리(spawn_elite)에는 쓰지 않는다
	assert_int(_fill(4)).is_equal(4)
