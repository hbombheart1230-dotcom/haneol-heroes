extends GdUnitTestSuite
## 와키자카 무리 부르기 (12-11, 메인 숫자): 그로기 근접 10 + 철포 4 한 번, 체력 70% 중장(광폭과 다른 중간 우두머리) + 근접 12 + 철포 5,
## 물러남 270px·4초 뒤 다시 뛰어듦, 근접 상한 24 (우두머리 포함, 대형 빼고), 괴롭히는 잡몹 피해 절반.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const WAKI := preload("res://data/enemies/waegun_commander.tres")
const CALLS := preload("res://data/combat/waki_calls.tres")

var player: Player
var sp: EnemySpawner
var now := 100.0


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 300)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	now = 100.0
	EnemyAttack.clock = func() -> float: return now


func after_test() -> void:
	EnemyAttack.clock = Callable()


func test_numbers_and_all_frames() -> void:
	for p in ["boss_frame", "boss_frame_fast", "boss_frame_vfast"]:
		assert_object((load("res://data/combat/%s.tres" % p) as BossFrameData).calls).is_same(CALLS)
	assert_int(CALLS.groggy_melee_count).is_equal(10)
	assert_int(CALLS.groggy_gunners.count).is_equal(4)
	assert_float(CALLS.groggy_gunners.reload_time).is_greater(60.0)  # 한 번만 쏨
	assert_float(CALLS.entrance_hp).is_equal(0.7)
	assert_int(CALLS.entrance_melee_count).is_equal(12)
	assert_int(CALLS.entrance_gunners.count).is_equal(5)
	assert_float(CALLS.fall_back_px).is_equal(270.0)
	assert_float(CALLS.fall_back_time).is_equal(4.0)
	assert_int(CALLS.melee_cap).is_equal(24)
	assert_bool(CALLS.groggy_gunners.member.id == &"waegun_gunner").is_true()


func test_harass_copy_half_damage_no_binds() -> void:
	var d := CALLS.groggy_melee
	var c := BossFrameCalls.harass(d, CALLS.harass_damage_mult)
	assert_int(c.attack.damage).is_equal(roundi(d.attack.damage * 0.5))
	assert_int(d.attack.damage).is_equal(15)  # 원본 그대로
	assert_object(BossFrameCalls.harass(d, CALLS.harass_damage_mult)).is_same(c)
	assert_float(c.attack.pull_distance + c.attack.push_distance + c.attack.root_time).is_equal(0.0)  # 묶지 않음
	assert_bool(c.blocks_hero).is_false()


func test_melee_cap_counts_boss_not_formations() -> void:
	var b: Enemy = sp.spawn_at(WAKI, Vector2.ZERO)
	b.set_physics_process(false)
	for i in 20:
		var x: Enemy = sp.spawn_at(CALLS.groggy_melee, Vector2(400 + i * 30, 0))
		x.set_physics_process(false)
	assert_int(BossFrameCalls.melee_alive(sp)).is_equal(21)
	assert_int(BossFrameCalls.rush(b, sp, CALLS.groggy_melee, 10, CALLS)).is_equal(3)  # 24 − 21


func test_entrance_mid_differs_from_frenzy_mid() -> void:
	var a := EnemyData.new()
	a.id = &"a"
	var c := EnemyData.new()
	c.id = &"c"
	var pool: Array[EnemyData] = [a, c]
	assert_object(BossFrameCalls.pick_mid(pool, CALLS.entrance_mid_slot)).is_not_same(pool[0])  # 광폭 queue_mids는 pool[0]부터
	var one: Array[EnemyData] = [a]
	assert_object(BossFrameCalls.pick_mid(one, CALLS.entrance_mid_slot)).is_same(a)  # 하나뿐이면 그것


func test_fall_back_then_returns() -> void:
	var b: Enemy = sp.spawn_at(WAKI, Vector2.ZERO)
	b.set_physics_process(false)
	b.attack.state = EnemyAttack.State.READY
	BossFallBack.start(b, CALLS)
	assert_float(b.attack.hold_left).is_equal_approx(4.0, 0.01)
	var v := BossFallBack.steer(b, Vector2(0, 100))
	assert_float(v.y).is_less(0.0)  # 영웅(아래) 반대쪽으로
	b.global_position = Vector2(0, -280)
	assert_object(BossFallBack.steer(b, Vector2(0, 100))).is_equal(Vector2.ZERO)  # 다 물러나 섬
	now += 4.1
	assert_bool(BossFallBack.active(b)).is_false()
	assert_object(BossFallBack.steer(b, Vector2(0, 100))).is_equal(Vector2(0, 100))
