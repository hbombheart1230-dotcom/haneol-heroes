extends GdUnitTestSuite
## 앞질러 쏘기 (EnemyTraitData.LEAD_SHOT, 메인 2026-12-03 원거리 견제 ①): 화살 예고 줄을 영웅이 가던 쪽 앞에.
## 만주 쏘는 적은 보통 1물결부터, 다른 전장은 어려움부터. 예고 줄은 그 자리에 그대로 뜬다 (숨은 예측 없음).

const MANCHURIA := ["archer", "khitan_bow_captain", "boss_general"]
const OTHERS := ["jurchen_archer", "cc_grasshopper", "waegun_gunner", "jurchen_bow_captain", "cc_hopper_captain", "waegun_gunner_captain"]


func after_test() -> void:
	EnemyAttack.active_windups = 0
	BossSim.reset_globals()


func _shot() -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SHOOT
	d.windup = 0.7
	d.trigger_range = 420.0
	d.projectile_speed = 520.0
	return d


func _hero(at: Vector2, vel: Vector2) -> Player:
	var p: Player = auto_free(Player.new())
	add_child(p)
	p.global_position = at
	p.velocity = vel
	return p


func test_lead_is_speed_times_windup_plus_flight() -> void:
	var v := SmartMoves.shot_lead(Vector2(100, 0), 0.7, 260.0, 520.0, 0.5, 150.0)
	assert_float(v.x).is_equal_approx(100.0 * (0.7 + 0.5) * 0.5, 0.01)
	assert_vector(SmartMoves.shot_lead(Vector2(342, 0), 0.7, 300.0, 520.0, 0.5, 150.0)).is_equal(Vector2(150, 0))  # 최대
	assert_vector(SmartMoves.shot_lead(Vector2(0, 0), 0.7, 300.0, 520.0, 0.5, 150.0)).is_equal(Vector2.ZERO)  # 서 있으면 지금 자리
	assert_float(SmartMoves.shot_lead(Vector2(100, 0), 0.7, 300.0, 0.0, 0.5, 150.0).x).is_equal_approx(35.0, 0.01)  # 속도 0: 날아갈 시간 없음


func test_shot_aims_ahead_only_when_on() -> void:
	var p := _hero(Vector2(0, -300), Vector2(342, 0))
	var a := EnemyAttack.new(_shot())
	a.begin_windup(Vector2.ZERO, p)
	assert_vector(a.target_point).is_equal(Vector2(0, -300))  # 꺼짐: 지금 자리 (보통 다른 전장 그대로)
	a = EnemyAttack.new(_shot())
	a.shot_lead_k = 0.5
	a.shot_lead_max = 150.0
	a.begin_windup(Vector2.ZERO, p)
	assert_vector(a.target_point).is_equal(Vector2(150, -300))
	assert_vector(a.aim_dir).is_equal(Vector2(150, -300).normalized())  # 예고 줄도 그 자리로


func test_melee_ignores_shot_lead() -> void:
	var d := _shot()
	d.kind = EnemyAttackData.Kind.SLAM
	var a := EnemyAttack.new(d)
	a.shot_lead_k = 0.5
	a.shot_lead_max = 150.0
	a.begin_windup(Vector2.ZERO, _hero(Vector2(0, -100), Vector2(342, 0)))
	assert_vector(a.target_point).is_equal(Vector2(0, -100))


func _spawned(id: String, level: int, wave: int, mode: int = 0) -> Enemy:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	sp.target = p
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	sp.difficulty_level = level
	sp.difficulty_mode = mode
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id), Vector2(0, -300))
	e.wave_number = wave
	EnemyTraits.adjust(e, Vector2.ZERO)  # 성질이 공격에 앞질러 쏘기를 건다 (실제 길)
	return e


func test_traits_set_lead_on_spawned_enemies() -> void:
	assert_float(_spawned("archer", 0, 1).attack.shot_lead_k).is_equal(0.5)  # 만주 보통 1물결
	assert_float(_spawned("jurchen_archer", 0, 6).attack.shot_lead_k).is_equal(0.0)  # 다른 전장 보통: 그대로
	assert_float(_spawned("jurchen_archer", 3, 1, 2).attack.shot_lead_k).is_equal(0.5)  # 지옥(가 예고)에서도 켬: 사격 줄은 보인다


func _lead(d: EnemyData, level: int, wave: int) -> bool:
	return d.active_traits(level, wave).any(func(t: EnemyTraitData) -> bool: return t.kind == EnemyTraitData.Kind.LEAD_SHOT)


func test_shipped_switches() -> void:
	for id: String in MANCHURIA:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_bool(_lead(d, 0, 1)).override_failure_message(id).is_true()  # 만주: 보통 1물결부터
		assert_bool(_lead(d, 0, 0)).override_failure_message(id).is_false()  # 물결 밖(시험 장면)은 꺼짐
		assert_bool(_lead(d, 2, 1)).override_failure_message(id).is_true()
	for id: String in OTHERS:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_bool(_lead(d, 0, 6)).override_failure_message(id).is_false()  # 다른 전장: 보통은 그대로
		assert_bool(_lead(d, 1, 6)).override_failure_message(id).is_false()
		assert_bool(_lead(d, 2, 1)).override_failure_message(id).is_true()  # 어려움부터
	for id: String in MANCHURIA + OTHERS:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		var t: Array = d.traits.filter(func(x: EnemyTraitData) -> bool: return x.kind == EnemyTraitData.Kind.LEAD_SHOT)
		assert_int(t.size()).override_failure_message(id).is_equal(1)
		assert_float(t[0].shot_lead_max).is_less_equal(150.0)  # 읽힘: 예고 0.7초에서 최대 150px
		assert_str(t[0].label).is_equal("앞질러 쏘기")
