extends GdUnitTestSuite
## 움직이는 거인 오이당 (12-14, 사용자 A '착지 틈'): 크기 405(그림 ×1.732, 3D 해상도 5.0 — 12-20 거인 키 맞춤), 걷지 않고 깡충 뛰기(hop_stop 안이면 제자리),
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
	BossSim.reset_globals()
	EnemyAttack.clock = Callable()


func _find(list: Array, rn: String) -> EnemyAttackData:
	for a: EnemyAttackData in list:
		if String(a.resource_name) == rn:
			return a
	return null


func test_giant_size_body_and_hop_data() -> void:
	assert_float(FROG.art_scale).is_equal_approx(1.732, 0.001)  # 190 → 270 → 405 (12-20 소다 키에 맞춤)
	assert_float(FROG.hires_render_scale).is_equal_approx(5.0, 0.001)  # 늘림 ≈1 (3.5면 희게 바램)
	assert_float(FROG.body_radius).is_equal(98.0)  # 그림과 같이 ×1.22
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


## 12-14 메인: 큰 적 몸 그림 안에 영웅 발이 들면 먹 테두리 — 빈 가장자리 몫은 덜어 내고 안쪽만.
func test_overlap_inside_picture_inner_rect() -> void:
	var d := OverlapRimData.new()
	var r := Rect2(Vector2(0, 0), Vector2(100, 200))
	assert_bool(HeroOverlap.inside(Vector2(50, 150), r, d)).is_true()
	assert_bool(HeroOverlap.inside(Vector2(10, 150), r, d)).is_false()  # 옆 빈 가장자리 (22%)
	assert_bool(HeroOverlap.inside(Vector2(50, 10), r, d)).is_false()  # 위 빈 가장자리 (12%)
	assert_bool(HeroOverlap.inside(Vector2(50, 250), r, d)).is_false()
	assert_bool(HeroOverlap.inside(Vector2(50, 150), Rect2(), d)).is_false()
	var def := OverlapRimData.get_default()
	assert_int(def.min_tier).is_equal(3)  # 대장급만
	assert_float(def.color.a).is_greater(0.0)
	assert_bool(def.color.r < 0.3 and def.color.g < 0.3 and def.color.b < 0.3).is_true()  # 먹빛 (빨강·금 아님)


## 12-14 메인: 초거대(크기 250+)만 맞음 번쩍을 약하게 (몸 전체 흰색 대신 ~40%), 값은 데이터.
func test_giant_hit_flash_softer() -> void:
	var rd := HitReactionData.new()
	var frog := load("res://data/enemies/cc_frog.tres") as EnemyData
	assert_float(frog.look_size).is_greater_equal(rd.giant_size)
	assert_float(rd.flash_mult(frog)).is_equal_approx(0.4, 0.001)
	var plain := EnemyData.new()
	assert_float(rd.flash_mult(plain)).is_equal(1.0)
	assert_float(rd.flash_mult(null)).is_equal(1.0)
	# 크기 기준표 (노트 boss_size_12-13): 구루시마 초거대 → 약하게. 12-16 거인화: 소다 → 약하게 (12-20 거인 키 맞춤: 넷 다 405), 모용희는 160으로 시작 (변신 뒤만 약하게, GiantForm.grown).
	var kurushima := load("res://data/enemies/myeongnyang_kurushima.tres") as EnemyData
	assert_float(kurushima.look_size).is_equal(405.0)
	assert_float(rd.flash_mult(kurushima)).is_equal_approx(0.4, 0.001)
	var murong := load("res://data/enemies/yodong_murongxi.tres") as EnemyData
	assert_float(murong.look_size).is_equal(160.0)
	assert_float(rd.flash_mult(murong)).is_equal(1.0)
	var soda := load("res://data/enemies/tsushima_pirate_chief.tres") as EnemyData
	assert_float(soda.look_size).is_equal(405.0)
	assert_float(rd.flash_mult(soda)).is_equal_approx(0.4, 0.001)


func test_overlap_turns_on_under_the_giant_only() -> void:
	var e: Enemy = sp.spawn_at(FROG, Vector2(0, 0))
	e.set_physics_process(false)
	var r := HeroOverlap.picture_rect(e.sprite)
	assert_float(r.size.y).is_greater(0.0)
	var o := HeroOverlap.new()
	player.global_position = r.get_center() + Vector2(0, r.size.y * 0.25)  # 몸 아래쪽 (배·발 근처)
	assert_bool(o.tick(0.2, player)).is_true()
	assert_bool(o.on).is_true()
	player.global_position = r.position + Vector2(-200, r.size.y * 0.5)  # 몸 밖 왼쪽
	o.tick(0.2, player)
	assert_bool(o.on).is_false()


## 12-14 메인: 거인은 따라붙는 내닫기가 없고 깡충 뛰어(+큰 뜀) 거리를 좁힌다 (test_boss_chase_report에서 빠진 대신).
## 순신이 1000 떨어져 가만히 있으면 10초 안에 260 안으로 오거나 영웅을 겨눈 예고를 시작하고, 그동안 몸이 영웅 쪽으로 다가왔다.
func test_giant_closes_distance_by_hopping() -> void:
	var d := ResourceLoader.load("res://data/enemies/cc_frog.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
	var sim := BossSim.new(self)
	sim.use_hero("res://data/heroes/yi_sun_sin.tres", 90.0, 170.0)
	await sim.setup(d, 11)
	sim.run(BossSim.Bot.DODGE, 6.0)  # 등장 멈춤이 풀린 뒤
	sim.player.global_position = sim.boss.global_position + Vector2(0, 1000.0)
	if sim.boss.attack:
		sim.boss.attack.cancel()
	sim.player.set_move_input(Vector2.ZERO)
	var start := sim.boss.global_position
	var t := 0.0
	var reached := -1.0
	while t < 10.0 and not sim.player.is_dead() and is_instance_valid(sim.boss):
		sim.run(BossSim.Bot.IDLE, 0.1)
		t += 0.1
		var gap := sim.player.global_position.distance_to(sim.boss.global_position)
		if gap <= 260.0 or (sim.boss.attack != null and sim.boss.attack.state == EnemyAttack.State.WINDUP):
			reached = t
			break
	var moved := sim.boss.global_position.distance_to(start) if is_instance_valid(sim.boss) else 0.0
	var dashes := 0
	if is_instance_valid(sim.boss) and sim.boss.has_meta(BossChaseDash.META):
		dashes = (sim.boss.get_meta(BossChaseDash.META) as BossChaseDash).dashes
	print("[giant-chase] cc_frog far 1000: engaged %.1fs moved %.0f dashes %d" % [reached, moved, dashes])
	sim.free_all()
	assert_float(reached).override_failure_message("giant never closed in").is_greater(0.0)
	assert_float(reached).is_less_equal(8.0)
	assert_float(moved).override_failure_message("giant did not hop toward the hero").is_greater(100.0)  # 깡충 한 번 170 (hop_distance)
	assert_int(dashes).is_equal(0)  # 거인은 따라붙는 내닫기 없음
