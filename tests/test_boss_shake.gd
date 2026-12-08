extends GdUnitTestSuite
## 우두머리 떨쳐내기 (BossShake, 사용자 12-08): 무력화가 아닌 우두머리에 걸린 글자 고리는 shake_delay초 뒤 깨지고
## 무력화 게이지가 깎인다. 졸병에 걸린 고리는 그대로, 무력화 동안에는 깨지 않는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const TRASH := preload("res://data/enemies/chaser.tres")

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 400)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	BossShake.reset()


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()


func _ring(on: Node2D, age: float) -> OrbitGlyphs:
	var o := OrbitGlyphs.new()
	o.follow = on
	o.radius = 110.0
	o.add_to_group(OrbitGlyphs.GROUP)
	sp.add_child(o)
	o.set_process(false)
	o.set_physics_process(false)
	o.global_position = on.global_position
	o._age = age
	return o


func test_boss_shakes_off_ring_and_gauge_chips() -> void:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	var young := _ring(b, 0.0)
	BossShake.tick(b)
	assert_bool(young.is_queued_for_deletion()).is_false()  # 아직 shake_delay 전
	young._age = 1.0
	BossShake.tick(b)
	assert_bool(young.is_queued_for_deletion()).is_true()
	assert_int(int(b.get_meta(BossShake.COUNT, 0))).is_equal(1)
	assert_float(BossBreak.ratio(b)).is_less(1.0)


func test_trash_ring_stays_and_broken_boss_keeps_it() -> void:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	var t: Enemy = sp.spawn_at(TRASH, Vector2(600, 0))
	t.set_physics_process(false)
	var on_trash := _ring(t, 1.0)
	BossShake.tick(b)
	assert_bool(on_trash.is_queued_for_deletion()).is_false()
	BossBreak.open(b)  # 무력화 동안은 다 먹음
	var on_boss := _ring(b, 1.0)
	BossShake.tick(b)
	assert_bool(on_boss.is_queued_for_deletion()).is_false()


## 우두머리 바로 곁이라도 다른 이를 따라가는 고리(졸병·영웅 자기 고리)는 그대로 (검토 12-08).
func test_near_rings_owned_by_others_stay() -> void:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	var t: Enemy = sp.spawn_at(TRASH, Vector2(60, 0))
	t.set_physics_process(false)
	var on_trash := _ring(t, 1.0)
	player.global_position = Vector2(40, 0)
	var on_hero := _ring(player, 1.0)
	BossShake.tick(b)
	assert_bool(on_trash.is_queued_for_deletion()).is_false()
	assert_bool(on_hero.is_queued_for_deletion()).is_false()
	assert_int(int(b.get_meta(BossShake.COUNT, 0))).is_equal(0)
