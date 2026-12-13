extends GdUnitTestSuite
## 대장 크기 (시험 화면 '대장 크기: 지금 / 1배', 12-11): 1배면 와키자카가 졸병 키로 — 그림·몸 판정·칼 닿는 거리가 같이 줄고,
## 돌진·충격파·갈고리 거리는 그대로.
## 출시 빌드(TestToggles 꺼짐)는 늘 '지금'. 다른 우두머리(duel_scale 0)는 그대로.

const WAKI := preload("res://data/enemies/waegun_commander.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
## 몸 키 (12-11 잼, 3D 뼈대 발→머리끝 m / 화면 높이 ortho m × 칸 px): 와키자카 1.73/2.6×224, 순신 1.66/2.0×256.
## 와키자카는 3D (render_scale 2, 우두머리 size_mult 1.25 포함), 순신은 sprite_scale 0.76. 졸병(구운 2D) ≈ 순신 × 0.96.
const WAKI_FRAME_PX := 1.73 / 2.6 * 224.0
const HERO_DRAWN := 1.66 / 2.0 * 256.0 * 0.76
const SOLDIER_DRAWN := HERO_DRAWN * 0.96
const BOSS_SIZE := 1.25  # BossDuelData.size_mult (몸 판정도 같이 크다 — 그대로)


func after_test() -> void:
	HitRecordLog.force = false
	GameSettings.test_toggles.erase("commander_size")
	TestToggles.restore_all()
	CommanderSize._data = null
	EvadeInvulnData._data = null


func test_one_x_matches_soldier_height_in_test_builds_only() -> void:
	assert_float(CommanderSize.art(WAKI)).is_equal(1.0)  # 출시 빌드 = 판정 '지금'
	HitRecordLog.force = true
	var it: Dictionary = TestToggles.items().filter(func(x: Dictionary) -> bool: return x["id"] == &"commander_size")[0]
	assert_str(String(it["label"])).is_equal("대장 크기")
	assert_str(TestToggles.value_text(it, 0)).is_equal("지금+고해상 기본")
	assert_str(TestToggles.value_text(it, 1)).is_equal("지금")
	assert_str(TestToggles.value_text(it, 2)).is_equal("1.1배")
	assert_str(TestToggles.value_text(it, 3)).is_equal("1배")
	GameSettings.test_toggles["commander_size"] = 2
	TestToggles.apply()
	assert_float(CommanderSize.art(WAKI)).is_equal_approx(0.68, 0.0001)
	var tall := WAKI_FRAME_PX * WAKI.sprite_scale * BOSS_SIZE * CommanderSize.art(WAKI)
	assert_float(tall / HERO_DRAWN).is_between(1.05, 1.2)  # 영웅 키 1.1배쯤
	GameSettings.test_toggles["commander_size"] = 3
	TestToggles.apply()
	assert_float(CommanderSize.art(WAKI)).is_equal_approx(0.62, 0.0001)
	var drawn := WAKI_FRAME_PX * WAKI.sprite_scale * BOSS_SIZE * CommanderSize.art(WAKI)
	assert_float(drawn).is_equal_approx(SOLDIER_DRAWN, 4.0)  # 졸병 키 (±4px)
	assert_float(WAKI_FRAME_PX * WAKI.sprite_scale * BOSS_SIZE / SOLDIER_DRAWN).is_greater(1.5)  # 지금은 1.6배쯤
	assert_float(CommanderSize.art(SOLDIER)).is_equal(1.0)  # 사람 대장만
	assert_float(CommanderSize.art(load("res://data/enemies/boss_general.tres"))).is_equal(1.0)
	GameSettings.test_toggles["commander_size"] = 1
	TestToggles.apply()
	assert_float(CommanderSize.art(WAKI)).is_equal(1.0)  # 지금
	assert_float(CommanderSize.look(WAKI)).is_equal(1.0)  # 지금: 기준표 그림 배율도 끔


func test_one_x_shrinks_body_and_blade_reach_only() -> void:
	HitRecordLog.force = true
	GameSettings.test_toggles["commander_size"] = 2  # 1.1배
	TestToggles.apply()
	var k := CommanderSize.art(WAKI)
	assert_array((load(CommanderSize.PATH) as CommanderSize).blade_kinds).is_equal([EnemyAttackData.Kind.CONE, EnemyAttackData.Kind.THRUST])  # 데이터에서 바로 (차례 무관)
	var c := CommanderSize.shape(WAKI)
	assert_object(c).is_not_same(WAKI)
	for i in WAKI.patterns.size():
		var a: EnemyAttackData = WAKI.patterns[i]
		var b: EnemyAttackData = c.patterns[i]
		if a.kind == EnemyAttackData.Kind.CONE:
			assert_float(b.radius).is_equal_approx(a.radius * k, 0.01)  # 쓸기·연타: 칼을 따라
			assert_float(b.trigger_range).is_equal(a.trigger_range)  # 시작 거리는 그대로
		else:
			assert_float(b.length).is_equal(a.length)  # 돌진·먼 돌진·갈고리 그대로
			assert_float(b.trigger_range).is_equal(a.trigger_range)
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = preload("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.set_physics_process(false)
	p.global_position = Vector2(0, 300)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.target = p
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	var e: Enemy = sp.spawn_at(c, Vector2.ZERO)
	e.set_physics_process(false)
	assert_float(e.size_mult).is_equal_approx(BOSS_SIZE * k, 0.001)  # 그림·몸 판정 같이
	assert_float(e.body_radius * e.size_mult).is_equal_approx(WAKI.body_radius * BOSS_SIZE * k, 0.01)
	assert_float(BossDuelPresence.scale_for(1.0, BOSS_SIZE, BossDuelData.of_data(c))).is_less(1.3)  # 체크 때 커짐은 평소 몫 그대로
	e.free()
	GameSettings.test_toggles["commander_size"] = 1
	TestToggles.apply()
	assert_object(CommanderSize.shape(WAKI)).is_same(WAKI)  # 지금
