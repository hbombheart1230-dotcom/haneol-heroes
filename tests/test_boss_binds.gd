extends GdUnitTestSuite
## 우두머리마다 고유한 묶기 (BossBinds, 사용자 고른 안): 만주 밀어내기(벽에 꽝 → 묶임), 경복궁 막아 두기(돌진 길 양옆 목책,
## 피해 띠 대신), 초충도 늪(혀로 끌어온 입 앞). 한산은 그대로 (갈고리 끌기).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const MANCHU := preload("res://data/enemies/boss_general.tres")
const GYEONG := preload("res://data/enemies/jurchen_chieftain.tres")
const FROG := preload("res://data/enemies/cc_frog.tres")

var player: Player
var sp: EnemySpawner


func before_test() -> void:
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
	EnemyAttack.active_windups = 0


func _attacks(d: EnemyData) -> Array:
	var out: Array = []
	var lists: Array = [d.patterns]
	for ph in d.phases:
		lists.append((ph as BossPhaseData).patterns)
	for l in lists:
		for a in l:
			var x: EnemyAttackData = a
			while x and not out.has(x):
				out.append(x)
				x = x.follow_up
	return out


func test_data_per_boss() -> void:
	var slam := 0
	for a: EnemyAttackData in _attacks(MANCHU):
		if a.wall_slam_root > 0.0:
			slam += 1
			assert_float(a.push_distance).is_greater_equal(300.0)
	assert_int(slam).is_greater_equal(1)  # 만주: 밀어내기
	assert_object(GYEONG.boss_feel.lane_flanks).is_null()  # 경복궁: 피해 띠 대신 벽
	for a: EnemyAttackData in _attacks(GYEONG):
		if a.kind == EnemyAttackData.Kind.CHARGE:
			assert_object(a.path_walls).is_not_null()
	for a: EnemyAttackData in _attacks(FROG):
		if a.kind == EnemyAttackData.Kind.PULL:
			assert_bool(a.patch_at_mouth and a.patch != null).is_true()  # 초충도: 끌어온 입 앞 늪


func _charger() -> Enemy:
	var e: Enemy = sp.spawn_at(GYEONG, Vector2.ZERO)
	e.set_physics_process(false)
	for a: EnemyAttackData in _attacks(GYEONG):
		if a.kind == EnemyAttackData.Kind.CHARGE and a.follow_up == null:
			e.attack.data = a
			break
	player.global_position = Vector2(0, 400)
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	return e


func test_walls_line_both_sides_of_the_path_with_a_cap() -> void:
	var e := _charger()
	var d := e.attack.data
	var spots := BossBinds.wall_spots(e.attack, d)
	assert_int(spots.size()).is_equal(d.path_wall_count * 2)
	for s in spots:
		assert_float(absf(s.x)).is_greater(d.width * 0.5)  # 길 밖 양옆 (길은 x = 0 줄)
	BossBinds.raise_walls(e, d)
	var walls := 0
	for c in sp.get_children():
		if c is Enemy and (c as Enemy).data == d.path_walls:
			walls += 1
	assert_int(walls).is_equal(mini(d.path_wall_count * 2, d.path_wall_cap))
	for i in 3:
		BossBinds.raise_walls(e, d)
	walls = 0
	for c in sp.get_children():
		if c is Enemy and (c as Enemy).data == d.path_walls:
			walls += 1
	assert_int(walls).is_less_equal(d.path_wall_cap)


func test_tell_shadow_lives_only_during_the_windup() -> void:
	var e := _charger()
	BossBinds.tell(e)
	var t: PathWallTell = null
	for c in sp.get_children():
		if c is PathWallTell:
			t = c
	assert_object(t).is_not_null()
	e.attack.cancel()
	t._process(0.016)
	assert_bool(t.is_queued_for_deletion()).is_true()


func test_mud_lands_at_the_mouth() -> void:
	var e: Enemy = sp.spawn_at(FROG, Vector2.ZERO)
	e.set_physics_process(false)
	player.global_position = Vector2(0, 500)
	for a: EnemyAttackData in _attacks(FROG):
		if a.patch_at_mouth:
			var at := BossBinds.patch_point(e, a)
			assert_float(at.y).is_greater(0.0)  # 영웅 쪽
			assert_float(at.length()).is_less(e.body_radius * e.size_mult + 60.0)  # 입 앞
			return
	fail("늪 공격 없음")


func test_push_into_a_wall_roots() -> void:
	var e: Enemy = sp.spawn_at(MANCHU, Vector2(0, -100))
	e.set_physics_process(false)
	var d: EnemyAttackData = null
	for a: EnemyAttackData in _attacks(MANCHU):
		if a.wall_slam_root > 0.0:
			d = a
	BossBinds.wall_slam(e, d, player)  # 영웅이 움직이지 않음 = 벽에 막힘
	await get_tree().create_timer(d.pull_time + 0.15).timeout
	assert_bool(player.cc_guard.rooted()).is_true()
