extends GdUnitTestSuite
## 목책 = 엄폐물 (사용자 2026-12-04 "자동 공격 대상에서 빼기, 기술·대시로만 부숨" · "저게 실제로 세종을 방해하나?"):
## 자동 공격이 목책을 고르지 않고, 평타 탄(세종 글자 탄)은 목책에 닿으면 피해 없이 막히며, 기술 탄은 그대로 부순다.
## 어려움+는 돌진 끝에서 멀리 선 원거리 영웅 앞에 가리개 목책 둘 (보통은 없음).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE := preload("res://scenes/projectile.tscn")
const WALL := "res://data/enemies/gyeongbok_palisade.tres"
const SOLDIER := "res://data/enemies/waegun_soldier.tres"

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.target = player
	sp.enemy_scene = ENEMY_SCENE
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func _spawn(path: String, at: Vector2) -> Enemy:
	var e := sp.spawn_at(load(path), at)
	e.set_physics_process(false)
	return e


func _shot(basic: bool) -> Projectile:
	var p: Projectile = PROJECTILE.instantiate()
	p.basic = basic
	p.damage = 12
	add_child(p)
	p.set_physics_process(false)
	return p


func test_auto_attack_skips_walls() -> void:
	var wall := _spawn(WALL, Vector2(0, -60))
	var foe := _spawn(SOLDIER, Vector2(0, -300))
	var a: AutoAttack = auto_free(AutoAttack.new())
	add_child(a)
	var list := a.enemies()
	assert_bool(list.has(wall)).is_false()
	assert_bool(list.has(foe)).is_true()


func test_basic_shot_is_stopped_without_harm_but_skill_shot_breaks() -> void:
	var wall := _spawn(WALL, Vector2.ZERO)
	var hurt := wall.get_node("HurtBox2D") as HurtBox2D
	var full := wall.health.current
	var p := _shot(true)
	p._on_area_entered(hurt)
	assert_int(wall.health.current).is_equal(full)  # 평타 탄: 피해 없음
	assert_bool(p.is_queued_for_deletion()).is_true()  # 막혀 사라짐
	var s := _shot(false)
	s._on_area_entered(hurt)
	assert_int(wall.health.current).is_less(full)  # 기술 탄: 그대로 맞는다
	var foe := _spawn(SOLDIER, Vector2(400, 0))
	var b := _shot(true)
	var hp := foe.health.current
	b._on_area_entered(foe.get_node("HurtBox2D") as HurtBox2D)
	assert_int(foe.health.current).is_less(hp)  # 다른 적은 평타가 그대로


func test_screen_only_on_hard_and_only_for_a_far_hero() -> void:
	var boss := _spawn(SOLDIER, Vector2.ZERO)
	boss.target = player
	var d: EnemyAttackData = null
	var chief := load("res://data/enemies/jurchen_chieftain.tres") as EnemyData
	var lists: Array = [chief.patterns]
	for ph in chief.phases:
		lists.append((ph as BossPhaseData).patterns)
	for l in lists:
		for x: EnemyAttackData in l:
			var y := x
			while y and d == null:
				if y.path_walls:
					d = y
				y = y.follow_up
	assert_object(d).is_not_null()
	assert_int(d.path_wall_screen_by_level[0]).is_equal(0)  # 보통은 그대로
	player.global_position = Vector2(0, 500)
	sp.boss_level = 0  # 우두머리 고유 수단 단계 (EnemySpawner.boss_level, 메인 12-08)
	assert_array(BossBinds.screen_spots(boss, d, Vector2.ZERO)).is_empty()  # 단계 0: 없음
	sp.boss_level = 1
	var got := BossBinds.screen_spots(boss, d, Vector2.ZERO)
	assert_int(got.size()).is_equal(2)
	for at: Vector2 in got:
		assert_float(at.y).is_between(200.0, 400.0)  # 우두머리와 영웅 사이, 영웅 쪽
	assert_float(absf(got[0].x - got[1].x)).is_greater(60.0)  # 사이 틈
	player.global_position = Vector2(0, 150)
	assert_array(BossBinds.screen_spots(boss, d, Vector2.ZERO)).is_empty()  # 가까운 영웅(근접)에겐 없음
