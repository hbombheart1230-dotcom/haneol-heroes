extends GdUnitTestSuite
## 왜 방패병 '길막이' (ShieldGrunt + 길막기 성질, 2026-12-04): 천천히 도는 앞면, 여러 번·무겁게 맞으면 방패 내림,
## 앞면에 닿은 내닫기 멈춤, 어려움 길막기·지옥 방패 벽, 신라 구원 물결 4~6 중갑 자리.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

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


func _man(at: Vector2) -> Enemy:
	var e := sp.spawn_at(load("res://data/enemies/silla_shieldman.tres") as EnemyData, at)
	e.set_physics_process(false)
	return e


func test_front_turns_slowly() -> void:
	var v := ShieldGrunt.turn(Vector2.RIGHT, Vector2.UP, 90.0, 0.5)
	assert_float(rad_to_deg(absf(Vector2.RIGHT.angle_to(v)))).is_equal_approx(45.0, 0.5)  # 반 초에 45°만
	assert_vector(ShieldGrunt.turn(Vector2.ZERO, Vector2.UP, 90.0, 0.1)).is_equal(Vector2.UP)  # 처음엔 바로


func test_six_front_hits_drop_the_shield() -> void:
	var e := _man(Vector2(0, -100))  # 영웅(0,0)은 아래
	e.set_meta(ShieldBlock.FACE, Vector2.DOWN)
	assert_bool(ShieldBlock.blocking(e)).is_true()
	for i in 5:
		ShieldBlock.on_hit(e, 10.0)
	assert_bool(ShieldGrunt.is_down(e, 10.0)).is_false()
	ShieldBlock.on_hit(e, 10.0)
	assert_bool(ShieldGrunt.is_down(e, 10.0)).is_true()
	assert_bool(ShieldGrunt.is_down(e, 13.1)).is_false()  # 3초 뒤 다시 듦


func test_heavy_hit_drops_at_once_and_back_is_open() -> void:
	var e := _man(Vector2(0, -100))
	e.set_meta(ShieldBlock.FACE, Vector2.UP)  # 영웅 반대쪽을 봄 = 영웅이 등 뒤
	assert_bool(ShieldBlock.blocking(e)).is_false()
	e.set_meta(ShieldBlock.FACE, Vector2.DOWN)
	ShieldBlock.on_hit(e, 20.0, true)
	assert_bool(ShieldGrunt.is_down(e, 21.9)).is_true()
	assert_bool(ShieldGrunt.is_down(e, 22.1)).is_false()
	assert_bool(e.health.is_dead()).is_false()  # 세운 방패와 달리 뒤 한 방에 쓰러지지 않는다


func test_front_stops_a_dash() -> void:
	var e := _man(Vector2(0, -50))
	e.set_meta(ShieldBlock.FACE, Vector2.DOWN)
	player.global_position = Vector2(0, 0)
	player._dash_time_left = 0.2
	player.velocity = Vector2(0, -600)  # 방패 쪽으로
	ShieldGrunt.tick(e, 1.0 / 60.0, 5.0)
	assert_float(player._dash_time_left).is_less(0.001)  # 막힘: 다음 걸음에 내닫기 끝 (DashAutoSkill.stop_long과 같게, 피해 없음)
	assert_int(player.health.current).is_equal(100)


func test_block_path_goes_ahead_of_walking_hero() -> void:
	var t := load("res://data/enemies/traits/v05_block_path.tres") as EnemyTraitData
	var dir := Vector2(0, 100)  # 위에서 영웅 쪽으로
	var out := ReadMoves.block_path_dir(dir, Vector2(0, -300), Vector2.ZERO, Vector2(200, 0), t)
	var goal := Vector2(t.block_ahead, 0)
	assert_float(out.normalized().dot((goal - Vector2(0, -300)).normalized())).is_greater(0.99)
	assert_float(out.length()).is_equal_approx(100.0, 0.01)
	assert_vector(ReadMoves.block_path_dir(dir, Vector2(0, -300), Vector2.ZERO, Vector2.ZERO, t)).is_equal(dir)  # 서 있으면 그대로


func test_numbers_and_levels() -> void:
	var d := load("res://data/enemies/silla_shieldman.tres") as EnemyData
	var heavy := load("res://data/enemies/waegun_heavy.tres") as EnemyData
	assert_int(d.max_hp).is_equal(heavy.max_hp)
	assert_int(d.attack.damage).is_equal(heavy.attack.damage)
	assert_float(d.attack.windup).is_equal(heavy.attack.windup)
	assert_array(d.active_traits(0, 6, 0)).is_empty()  # 보통은 그냥 앞에 섬
	var hard := d.active_traits(2, 1, 1).map(func(t: EnemyTraitData) -> String: return String(t.id))
	assert_array(hard).is_equal(["v05_block_path"])
	var hell := d.active_traits(3, 1, 2).map(func(t: EnemyTraitData) -> String: return String(t.id))
	assert_array(hell).contains(["v05_block_path", "v05_shield_wall"])


func test_silla_waves_put_shields_in_3_5_6_only() -> void:
	var st := load("res://data/stages/silla_relief_400.tres") as StageTheme
	var counts := []
	for w: WaveData in st.waves.waves:
		counts.append(w.enemies.filter(func(e: EnemyData) -> bool: return e.id == &"silla_shieldman").size())
	assert_array(counts).is_equal([0, 0, 4, 0, 6, 4])  # 12-29 벽을 쌓을 만큼 (물결의 전체 수는 그대로)


func test_dash_away_is_not_blocked() -> void:
	var e := _man(Vector2(0, -50))
	e.set_meta(ShieldBlock.FACE, Vector2.DOWN)
	player.global_position = Vector2(0, 0)
	player._dash_time_left = 0.2
	player.velocity = Vector2(600, 0)  # 옆으로 빠짐
	ShieldGrunt.tick(e, 1.0 / 60.0, 5.0)
	assert_float(player._dash_time_left).is_greater(0.1)


func test_scattered_hits_do_not_add_up() -> void:
	var e := _man(Vector2(0, -100))
	e.set_meta(ShieldBlock.FACE, Vector2.DOWN)
	for i in 5:
		ShieldBlock.on_hit(e, 10.0 + i * 5.0)  # 5초 간격
	assert_bool(ShieldGrunt.is_down(e, 31.0)).is_false()


func test_northern_copies_match_and_sit_in_3_5_6() -> void:
	var silla := load("res://data/enemies/silla_shieldman.tres") as EnemyData
	for pair in [["four_garrisons_1443", "fg_shieldman"], ["yodong_402", "yodong_shieldman"]]:
		var d := load("res://data/enemies/%s.tres" % pair[1]) as EnemyData
		assert_int(d.max_hp).override_failure_message(pair[1]).is_equal(silla.max_hp)
		assert_object(d.behaviour).is_same(silla.behaviour)
		assert_int(d.traits.size()).is_equal(silla.traits.size())
		assert_object(d.sprite_sheet).is_not_same(silla.sprite_sheet)  # 북방 그림 (임시 중갑)
		var st := load("res://data/stages/%s.tres" % pair[0]) as StageTheme
		var counts := []
		for w: WaveData in st.waves.waves:
			counts.append(w.enemies.filter(func(e: EnemyData) -> bool: return e.id == StringName(pair[1])).size())
		var want := [0, 0, 4, 0, 6, 4]  # 요동(2장)도 제 방패병만 (예전 5물결 신라 왜 방패병 둘은 3장 적이라 뺌, 수치표 적 배치표 규칙 12-06)
		assert_array(counts).override_failure_message(pair[0]).is_equal(want)
