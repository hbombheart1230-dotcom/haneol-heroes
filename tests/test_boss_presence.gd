extends GdUnitTestSuite
## 존재감 (12-11, 메인 숫자): 밀치기 180 → 360, 끌기 × 2, 맞으면 멈춤 0.08초 + 흔들림, 큰 수 예고 당김 + 0.7배 0.15초, 군기 × 2.

const WAKI := preload("res://data/enemies/waegun_commander.tres")
const FRAMES := ["boss_frame", "boss_frame_fast", "boss_frame_vfast"]


func test_numbers() -> void:
	for p in FRAMES:
		var f := load("res://data/combat/%s.tres" % p) as BossFrameData
		assert_float(f.brace.attack.push_distance).is_equal(360.0)
		assert_float(f.control_hit_stop).is_equal(0.08)
		assert_float(f.control_shake).is_greater(0.0)
		assert_float(f.tell_slow).is_equal(0.7)
		assert_float(f.tell_slow_time).is_equal(0.15)
		assert_float(f.tell_zoom).is_greater(1.0)
		assert_float(f.plant_scale).is_equal(2.0)
		assert_float(f.drag_ink_min_move).is_equal(2.0)  # 끌린 자국 문턱 (데이터, 예전 코드 값 그대로)
	assert_object(WAKI.boss_feel.frenzy_push).is_null()  # 4기술: 방패 밀치기는 뽑기 묶음으로 (12-13)
	assert_float(load("res://data/enemies/frenzy/waki_shield_push.tres").push_distance).is_equal(440.0)
	assert_float(WAKI.boss_feel.frenzy_pull.pull_distance).is_equal(440.0)  # 광폭 끌기 = ② 갈고리
	assert_float(load("res://data/enemies/frenzy/hansan_chain_pull.tres").pull_distance).is_equal(220.0)  # 다른 장수 그대로
	for ph in [WAKI.patterns] + WAKI.phases.map(func(x: BossPhaseData) -> Array: return x.patterns):
		for a: EnemyAttackData in ph:
			if a.kind == EnemyAttackData.Kind.PULL:
				assert_float(a.pull_distance).is_equal(440.0)


func test_plant_doubles_flag_only_for_frame() -> void:
	var player: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 500)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.target = player
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	var b: Enemy = sp.spawn_at(WAKI, Vector2.ZERO)
	var w: Enemy = sp.spawn_at(preload("res://data/enemies/waegun_flag.tres"), Vector2(100, 0))
	var k := w.size_mult
	BossPresence.on_plant(b, w)
	assert_float(w.size_mult).is_equal_approx(k * 2.0, 0.001)
	var other: Enemy = sp.spawn_at(preload("res://data/enemies/boss_general.tres"), Vector2(0, 300))
	BossPresence.on_plant(other, w)  # 틀 없는 우두머리: 그대로
	assert_float(w.size_mult).is_equal_approx(k * 2.0, 0.001)
