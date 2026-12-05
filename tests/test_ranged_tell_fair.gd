extends GdUnitTestSuite
## 원거리 예고 억울함 고침 (사용자 16.1 초충도 '방아깨비 예고에 그냥 맞아 죽음', 메인 12-05 가·나·다·라):
## 가 맞는 폭 띠, 나 방아깨비 명궁 이어 쏘기 예고 0.8초, 다 뛰는 중엔 겨누지 않음, 라 밝은 바닥 조준선 그림자.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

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
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	RangedTelegraphData.floor_shadow_mult = 1.0
	BossSim.reset_globals()
	EnemyAttack.active_windups = 0


func test_band_matches_real_hit_width() -> void:
	var d := RangedTelegraphData.default()
	assert_float(d.band_alpha).is_greater(0.0)
	var arrow: EnemyArrow = auto_free(load("res://scripts/combat/enemy_arrow.gd").new())
	assert_float(d.band_hero_radius).is_equal(arrow.player_radius)  # 띠 폭 = 실제 판정 (탄 + 영웅)


func test_band_adds_geometry_in_same_batch() -> void:
	var g := (load("res://data/enemies/cc_grasshopper.tres") as EnemyData)
	var e := sp.spawn_at(g, Vector2(0, -300))
	e.set_physics_process(false)
	player.global_position = Vector2.ZERO
	e.attack.set("_cooldown", 0.0)
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	var with := InkBatch.new()
	RangedTelegraph.paint(e, with, Vector2.ZERO, 0.9, false, 1)
	var d := RangedTelegraphData.default()
	var keep := d.band_alpha
	d.band_alpha = 0.0
	var without := InkBatch.new()
	RangedTelegraph.paint(e, without, Vector2.ZERO, 0.9, false, 1)
	d.band_alpha = keep
	assert_int(with.points.size()).is_greater(without.points.size())  # 띠가 더해짐 (한 묶음 = 그리기 호출 그대로)
	e.attack.cancel()


func test_captain_chain_shots_warn_at_least_08() -> void:
	var d := load("res://data/enemies/cc_hopper_captain.tres") as EnemyData
	var a: EnemyAttackData = d.patterns[0] if not d.patterns.is_empty() else d.attack
	while a:
		assert_float(a.windup).is_greater_equal(0.8)  # 중간 우두머리 예고 0.8초 이상 (2·3발째 0.55였음)
		a = a.follow_up


func test_no_windup_while_hopping() -> void:
	var e := sp.spawn_at(load("res://data/enemies/cc_grasshopper.tres") as EnemyData, Vector2(0, -250))
	e.set_physics_process(false)
	player.global_position = Vector2.ZERO
	e.attack.set("_cooldown", 0.0)
	e.brain._hop_left = 0.3
	e._physics_process(1.0 / 60.0)
	assert_int(e.attack.state).is_equal(EnemyAttack.State.READY)  # 뛰는 중엔 겨누지 않음


func test_light_floor_shadow() -> void:
	var st := load("res://data/stages/chochungdo.tres") as StageTheme
	assert_float(st.ranged_shadow_mult).is_greater(1.0)
	assert_float((load("res://data/stages/hansan_1592.tres") as StageTheme).ranged_shadow_mult).is_equal(1.0)


func test_band_width_is_steady_along_the_line() -> void:
	var d := RangedTelegraphData.default()
	var b := InkBatch.new()
	RangedTelegraph._line(b, d, 7.0, 0.0, Vector2.ZERO, Vector2(650, 0), 72.0, Color.WHITE, true)
	var want := 72.0 * (d.brush_width_mult if d.brush_art else 1.0)
	for i in range(0, b.points.size(), 4):  # 마디마다 위아래 폭이 같다 (가까운 쪽도 가늘어지지 않음)
		assert_float(absf(b.points[i + 3].y - b.points[i].y)).is_equal_approx(want, 0.01)
