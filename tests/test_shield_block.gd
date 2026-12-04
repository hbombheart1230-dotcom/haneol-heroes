extends GdUnitTestSuite
## 신라 구원 '왜 궁수 장' 나무 방패 (ShieldBlock, 2026-12-04 사용자 "허접" → 막고 되쏘기 + 앞만 막고 뒤 열림, 진짜 방패 그림).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/gwanggaeto.tres")
	add_child(player)
	player.set_physics_process(false)
	player.health.max = 100
	player.health.current = 100
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	sp.difficulty_mode = 2  # 지옥: 영웅 읽기·아군과 합 모두 켜짐 (보통 압박 판은 test_move_tier)
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()
	EnemyAttack.active_windups = 0


func _spawn(id: String, at: Vector2) -> Enemy:
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at)
	e.set_physics_process(false)
	return e


## 방패 하나를 궁수 장(위)과 영웅(아래) 사이에, 앞면은 아래(영웅 쪽).
func _pair() -> Array:
	var archer := _spawn("silla_archer", Vector2(0, -400))
	var shield := _spawn("silla_wood_shield", Vector2(0, -200))
	ShieldBlock.planted(shield, archer, Vector2.DOWN)
	player.global_position = Vector2(0, 0)
	return [archer, shield]


func test_numbers_same_as_borrowed_bamboo_and_has_art() -> void:
	var old := load("res://data/enemies/hansan_bamboo_shield.tres") as EnemyData
	var d := load("res://data/enemies/silla_wood_shield.tres") as EnemyData
	assert_int(d.max_hp).is_equal(old.max_hp)
	assert_float(d.lifetime).is_equal(old.lifetime)
	assert_float(d.body_radius).is_equal(old.body_radius)
	assert_object(d.sprite_sheet).is_not_null()  # 그림 없는 검은 덩어리가 아니라 방패 그림
	assert_bool(d.sprite_sheet.has_anim("idle")).is_true()
	var archer := load("res://data/enemies/silla_archer.tres") as EnemyData
	var found := false
	for a: EnemyAttackData in archer.patterns + [archer.attack]:
		var cur := a
		while cur:
			found = found or cur.spawn_on_strike == d
			cur = cur.follow_up
	assert_bool(found).is_true()


func test_front_is_fixed_toward_hero() -> void:
	var pair := _pair()
	var shield: Enemy = pair[1]
	assert_vector(ShieldBlock.facing(shield, Vector2.UP)).is_equal(Vector2.DOWN)
	assert_bool(ShieldBlock.blocking(shield)).is_true()
	player.global_position = Vector2(0, -300)  # 방패와 궁수 장 사이 = 뒤
	assert_bool(ShieldBlock.blocking(shield)).is_false()  # 영웅을 따라 돌지 않는다


func test_front_takes_less_than_back() -> void:
	var shield: Enemy = _pair()[1]
	EnemyDamage.update_mult(shield)
	var front := shield._damage_mult
	player.global_position = Vector2(0, -300)
	EnemyDamage.update_mult(shield)
	assert_float(front).is_less(shield._damage_mult)


func test_front_block_makes_archer_shoot_back_once_per_gap() -> void:
	var pair := _pair()
	var archer: Enemy = pair[0]
	var shield: Enemy = pair[1]
	archer.attack.set("_cooldown", 5.0)
	ShieldBlock.on_hit(shield, 10.0)
	assert_float(archer.attack.cooldown_left()).is_less_equal(0.0)  # 바로 겨눔 (예고는 원래 그대로)
	archer.attack.set("_cooldown", 5.0)
	ShieldBlock.on_hit(shield, 11.0)  # 2.5초 안
	assert_float(archer.attack.cooldown_left()).is_greater(4.0)
	ShieldBlock.on_hit(shield, 13.0)
	assert_float(archer.attack.cooldown_left()).is_less_equal(0.0)
	assert_bool(shield.health.is_dead()).is_false()


func test_back_hit_breaks_and_archer_flinches() -> void:
	var pair := _pair()
	var archer: Enemy = pair[0]
	var shield: Enemy = pair[1]
	player.global_position = Vector2(0, -300)
	ShieldBlock.on_hit(shield, 10.0)
	await get_tree().process_frame  # 쓰러뜨리기는 맞는 처리 뒤로 미룸
	assert_bool(not is_instance_valid(shield) or shield.health.is_dead()).is_true()  # 쓰러져 사라짐
	assert_bool(archer.is_stunned()).is_true()


func test_back_break_through_real_damage_dies_once() -> void:
	var shield: Enemy = _pair()[1]
	player.global_position = Vector2(0, -300)
	var deaths := [0]
	shield.killed.connect(func(_e: Enemy) -> void: deaths[0] += 1)
	shield.health.damage(5)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(not is_instance_valid(shield) or shield.health.is_dead()).is_true()  # 쓰러져 사라짐
	assert_int(deaths[0]).is_equal(1)  # 두 번 쓰러지지 않음 (경험치·처치 수 두 번 X)


func test_one_direction_sheet_has_no_missing_facing() -> void:
	var sheet := (load("res://data/enemies/silla_wood_shield.tres") as EnemyData).sprite_sheet
	assert_int(sheet.dir_index(Vector2.ZERO)).is_equal(0)
	assert_int(sheet.dir_index(Vector2.RIGHT)).is_equal(0)


func test_other_enemies_untouched() -> void:
	var soldier := _spawn("waegun_soldier", Vector2(100, 0))
	assert_bool(ShieldBlock.holds(soldier)).is_false()
	ShieldBlock.on_hit(soldier, 1.0)
	assert_bool(soldier.health.is_dead()).is_false()
	var heavy := _spawn("waegun_heavy", Vector2(-100, 0))
	assert_vector(ShieldBlock.facing(heavy, Vector2.LEFT)).is_equal(Vector2.LEFT)  # 왜군 방패 무사는 영웅을 따라 돈다 (그대로)
