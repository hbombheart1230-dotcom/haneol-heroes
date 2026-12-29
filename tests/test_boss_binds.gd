extends GdUnitTestSuite
## 우두머리마다 고유한 묶기 (BossBinds, 사용자 고른 안): 만주 밀어내기(벽에 꽝 → 묶임), 경복궁 막아 두기(돌진 길 양옆 목책,
## 피해 띠 대신), 초충도 늪(혀로 끌어온 입 앞). 한산은 그대로 (갈고리 끌기).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const MANCHU := preload("res://data/enemies/boss_general.tres")
const GYEONG := preload("res://tests/data/galdahap_19_2e.tres")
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
	for a: EnemyAttackData in _attacks(MANCHU):  # 만주: 벽 묶기 밀치기는 12-14 말 돌진 2연과 함께 빠짐 (말 위 활) — 남은 것이 있으면 세게 민다
		if a.wall_slam_root > 0.0:
			assert_float(a.push_distance).is_greater_equal(300.0)
	assert_object(GYEONG.boss_feel.lane_flanks).is_null()  # 경복궁: 피해 띠 대신 벽
	for a: EnemyAttackData in _attacks(GYEONG):
		if a.kind == EnemyAttackData.Kind.CHARGE:
			assert_object(a.path_walls).is_not_null()
	for a: EnemyAttackData in _attacks(FROG):
		if a.kind == EnemyAttackData.Kind.PULL:
			assert_bool((a.patch_at_mouth and a.patch != null) or a.debuff != null).is_true()  # 초충도: 끌어온 입 앞 늪, 혀로 삼키기는 뱉은 자리에 (12-23)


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
	for a: EnemyAttackData in _attacks(preload("res://data/enemies/cc2_old_frog.tres")):  # 늪을 깔던 혀 (오이당은 12-23 삼키기로)
		if a.patch_at_mouth:
			var at := BossBinds.patch_point(e, a)
			assert_float(at.y).is_greater(0.0)  # 영웅 쪽
			assert_float(at.length()).is_less(e.body_radius * e.size_mult + 60.0)  # 입 앞
			return
	fail("늪 공격 없음")


## 벽 꽝은 물리 틱으로 센다 (TickDelay). SceneTree 타이머로 기다리면 앞 스위트가 길게 잡아먹은 프레임(150ms쯤부터)이
## 타이머에만 셈해져, 묶이기 2~3틱 전에 확인했다 (넓은 묶음에서만 가끔 실패, 12-29).
func _physics_seconds(sec: float) -> void:
	for i in ceili(sec * Engine.physics_ticks_per_second):
		await get_tree().physics_frame


func test_push_into_a_wall_roots() -> void:
	var e: Enemy = sp.spawn_at(MANCHU, Vector2(0, -100))
	e.set_physics_process(false)
	var d := EnemyAttackData.new()  # 옛 만주 둘째 말 돌진(12-14 전 Gu_ride2)의 밀치기·묶기 칸 — 엔진 규칙 시험 (데이터에서는 빠짐)
	d.kind = EnemyAttackData.Kind.CHARGE
	d.push_distance = 320.0
	d.pull_time = 0.3
	d.wall_slam_root = 0.6
	assert_bool(player.apply_control(e, Vector2.ZERO, d.pull_time)).is_true()  # 게임처럼 밀치기가 먼저 버팀을 건다 (독립 검토: 이 뒤 묶기가 늘 막히던 것)
	BossBinds.wall_slam(e, d, player)  # 영웅이 움직이지 않음 = 벽에 막힘
	await _physics_seconds(d.pull_time + 0.15)
	assert_bool(player.cc_guard.rooted()).is_true()


## 목책은 영웅을 막는다 (blocks_hero → 장애물 층 16). 다른 적은 그대로 막지 않음.
func test_palisade_blocks_hero() -> void:
	var w: Enemy = sp.spawn_at(load("res://data/enemies/gyeongbok_palisade.tres"), Vector2(200, 0))
	assert_int(w.collision_layer & 16).is_equal(16)
	var t: Enemy = sp.spawn_at(load("res://data/enemies/chaser.tres"), Vector2(-200, 0))
	assert_int(t.collision_layer & 16).is_equal(0)


## 잘린 돌진 길이(reach)만큼만 벽 자리를 늘어놓는다.
func test_wall_spots_follow_clipped_reach() -> void:
	var e: Enemy = sp.spawn_at(load("res://tests/data/galdahap_19_2e.tres"), Vector2.ZERO)
	e.set_physics_process(false)
	var d: EnemyAttackData = null
	for a: EnemyAttackData in _attacks(load("res://tests/data/galdahap_19_2e.tres")):
		if a.path_walls:
			d = a
	e.attack.aim_origin = Vector2.ZERO
	e.attack.aim_dir = Vector2.RIGHT
	for at: Vector2 in BossBinds.wall_spots(e.attack, d, 100.0):
		assert_float(at.x).is_less_equal(100.0)


## 목책은 맞아도 체력 막대가 없다 (hide_hp_bar, 지형처럼 읽힘). 다른 적은 그대로 나온다.
func test_palisade_has_no_hp_bar() -> void:
	GameSettings.enemy_hp_bars = true  # 설정 기본값에 기대지 않게 (독립 검토)
	var bars: EnemyBars = auto_free(EnemyBars.new())
	add_child(bars)
	var w: Enemy = sp.spawn_at(load("res://data/enemies/gyeongbok_palisade.tres"), Vector2(200, 0))
	var t: Enemy = sp.spawn_at(load("res://data/enemies/chaser.tres"), Vector2(-200, 0))
	w.health.current = w.health.max - 1
	t.health.current = t.health.max - 1
	assert_int(bars.bars().size()).is_equal(1)
