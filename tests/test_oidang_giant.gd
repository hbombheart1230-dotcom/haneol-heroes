extends GdUnitTestSuite
## 움직이는 거인 오이당 (12-14, 사용자 A '착지 틈'): 크기 270(그림 ×1.42, 3D 해상도 5.0), 걷지 않고 깡충 뛰기(hop_stop 안이면 제자리),
## 크게 뛰는 수(giant_leap)·필살 뛰어오름 뒤 1.6초만 제대로 맞음(그 밖엔 ×0.7, 구루시마 뱃전 장치 조류 0), 그림자가 내려앉을수록 커짐,
## 착지 때 진흙 튐, 깡충 착지마다 '쿵'(피해 없음).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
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
	player.global_position = Vector2(0, 300)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()


func _find(list: Array, rn: String) -> EnemyAttackData:
	for a: EnemyAttackData in list:
		if String(a.resource_name) == rn:
			return a
	return null


func test_giant_size_body_and_hop_data() -> void:
	assert_float(FROG.art_scale).is_equal_approx(1.42, 0.001)  # 190 → 270
	assert_float(FROG.hires_render_scale).is_equal_approx(5.0, 0.001)  # 늘림 ≈1 (3.5면 희게 바램)
	assert_float(FROG.body_radius).is_equal(80.0)
	assert_float(FROG.move_speed).is_equal(0.0)  # 걷지 않음 — 뛰기만
	assert_float(FROG.boss_feel.chase_speed).is_equal(0.0)
	assert_object(FROG.boss_feel.chase_dash).is_null()  # 따라붙기는 크게 뛰기로
	assert_int(FROG.behaviour.style).is_equal(EnemyBehaviourData.Style.HOP)
	assert_float(FROG.behaviour.hop_stop).is_greater(0.0)


func test_big_leap_in_every_phase_and_opens_mud_window() -> void:
	var lists: Array = [FROG.patterns]
	for ph: BossPhaseData in FROG.phases:
		lists.append(ph.patterns)
	lists.append(FROG.boss_feel.extra_phase.patterns)
	for l: Array in lists:
		var a := _find(l, "giant_leap")
		assert_object(a).is_not_null()
		assert_bool(a.leap).is_true()
		assert_float(a.leap_shadow_grow).is_greater(0.0)
		assert_object(a.leap_land_vfx).is_not_null()
		assert_float(a.min_range).is_greater(_find(l, "read_pull").min_range)  # 가까우면 기술 4개, 멀면 뛰어 덮침
	var g := FROG.boss_feel.fixed_giant
	assert_bool(g.open_after.has("giant_leap") and g.open_after.has("beat_leap")).is_true()
	assert_float(g.current_speed).is_equal(0.0)
	assert_float(g.closed_mult).is_equal_approx(0.7, 0.001)
	assert_float(g.open_time).is_equal_approx(1.6, 0.001)
	assert_object(g.hop_land_vfx).is_not_null()
	assert_object(FROG.boss_feel.big_beat.attack.leap_land_vfx).is_not_null()


func test_hop_stops_short_of_the_hero() -> void:
	var e: Enemy = sp.spawn_at(FROG, Vector2.ZERO)
	e.set_physics_process(false)
	e.target = player
	player.global_position = Vector2(0, 1000)
	assert_float(EnemySteer.hop_dir(e).length()).is_equal_approx(1.0, 0.001)  # 멀면 한 번 다 뜀
	player.global_position = Vector2(0, FROG.behaviour.hop_stop + FROG.behaviour.hop_distance * 0.5)
	assert_float(EnemySteer.hop_dir(e).length()).is_equal_approx(0.5, 0.01)  # 남은 거리만큼만
	player.global_position = Vector2(0, FROG.behaviour.hop_stop * 0.5)
	assert_vector(EnemySteer.hop_dir(e)).is_equal(Vector2.ZERO)  # 안이면 제자리
	assert_vector(e.brain.tick_hop(5.0, Vector2.ZERO, false)).is_equal(Vector2.ZERO)
	assert_bool(e.brain.is_hopping()).is_false()


func test_window_after_big_leap_only() -> void:
	var e: Enemy = sp.spawn_at(FROG, Vector2.ZERO)
	e.set_physics_process(false)
	var g := FixedGiant.of(e)
	if g == null:
		g = FixedGiant.attach(e, sp, FROG.boss_feel.fixed_giant)
	g.tick(0.05)
	assert_float(FixedGiant.mult(e)).is_equal_approx(0.7, 0.001)  # 닫힘
	g.open(g.data.open_time)
	g.tick(0.05)
	assert_float(FixedGiant.mult(e)).is_equal_approx(1.0, 0.001)  # 박힘 = 제대로 맞음
	assert_vector(FixedGiant.drift(player)).is_equal(Vector2.ZERO)  # 조류 없음
	for i in 40:
		g.tick(0.05)
	assert_float(FixedGiant.mult(e)).is_equal_approx(0.7, 0.001)


func test_shadow_grows_as_it_comes_down() -> void:
	var e: Enemy = sp.spawn_at(FROG, Vector2.ZERO)
	e.set_physics_process(false)
	e.target = player
	e.attack.data = _find(FROG.patterns, "giant_leap")
	player.global_position = Vector2(0, 500)
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	EnemyActions.on_windup(e)
	e.attack.tick(e.attack.data.windup * 0.5, e.global_position, player)  # 높이 떠 있음
	var high := EnemyLeap.grow_k(e)
	assert_float(high).is_less(0.7)
	e.attack.tick(e.attack.windup_left() - 0.01, e.global_position, player)  # 거의 내려앉음
	assert_float(EnemyLeap.grow_k(e)).is_greater(0.95)
