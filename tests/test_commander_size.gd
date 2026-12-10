extends GdUnitTestSuite
## 대장 크기 (시험 화면 '대장 크기: 지금 / 1배', 12-11): 1배면 와키자카 그림이 졸병 키로 (그림·그림자 배율만), 판정·공격 거리는 그대로.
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


func test_one_x_matches_soldier_height_in_test_builds_only() -> void:
	assert_float(CommanderSize.art(WAKI)).is_equal(1.0)  # 출시 빌드 = 지금
	HitRecordLog.force = true
	var it: Dictionary = TestToggles.items().filter(func(x: Dictionary) -> bool: return x["id"] == &"commander_size")[0]
	assert_str(String(it["label"])).is_equal("대장 크기")
	assert_str(TestToggles.value_text(it, 0)).is_equal("지금")
	assert_str(TestToggles.value_text(it, 1)).is_equal("1배 기본")
	TestToggles.apply()  # 기본 = 1배
	var drawn := WAKI_FRAME_PX * WAKI.sprite_scale * BOSS_SIZE * CommanderSize.art(WAKI)
	assert_float(drawn).is_equal_approx(SOLDIER_DRAWN, 4.0)  # 졸병 키 (±4px)
	assert_float(WAKI_FRAME_PX * WAKI.sprite_scale * BOSS_SIZE / SOLDIER_DRAWN).is_greater(1.5)  # 지금은 1.6배쯤
	assert_float(CommanderSize.art(SOLDIER)).is_equal(1.0)  # 사람 대장만
	assert_float(CommanderSize.art(load("res://data/enemies/boss_general.tres"))).is_equal(1.0)
	GameSettings.test_toggles["commander_size"] = 0
	TestToggles.apply()
	assert_float(CommanderSize.art(WAKI)).is_equal(1.0)  # 지금


func test_sprite_scales_but_hitbox_and_reach_stay() -> void:
	HitRecordLog.force = true
	TestToggles.apply()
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
	var e: Enemy = sp.spawn_at(WAKI, Vector2.ZERO)
	e.set_physics_process(false)
	var k := CommanderSize.of(e)
	assert_float(k).is_less(1.0)
	var ratio := float(e.get_meta(EnemySprite.TEX_RATIO, 1.0))  # 3D 화면 배율 (와키자카 2)
	assert_float(EnemySprite.base_scale(e)).is_equal_approx(WAKI.sprite_scale * e.size_mult * k / ratio, 0.001)
	assert_float(e.sprite.scale.x).is_equal_approx(WAKI.sprite_scale * e.size_mult * k / ratio, 0.001)
	assert_float(e.body_radius).is_equal(WAKI.body_radius)  # 몸 판정 그대로
	for x in e.data.patterns:  # 공격 거리는 데이터 그대로 (그림만 작아짐)
		assert_float(x.trigger_range).is_greater(0.0)
	assert_float(e.data.patterns[1].length).is_equal(460.0)  # 돌진 길이 그대로
	e.free()
