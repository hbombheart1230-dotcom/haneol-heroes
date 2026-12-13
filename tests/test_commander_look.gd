extends GdUnitTestSuite
## 정예·중장 조금 크게 (사용자 12-13 "정예 중장들 조금만 더 키워줘"): 등급 배율(CommanderSize elite_look_mult·mid_look_mult)을
## 적 자료 art_scale 위에 곱해 그림만 (정예 105~110 → 115~118, 중장 120 → 130). 몸 판정·닿는 거리·속도는 그대로, 대장·졸병 그대로.
## 3D는 render_scale도 같은 몫이라 S20 늘림이 그대로. 시험 스위치 '정예·중장 크기'가 '지금'이면 끔.

const Warm := preload("res://scripts/art/live3d/live3d_warm_rig.gd")
const ELITE := preload("res://data/enemies/my_ronin_elite.tres")  # 구운 그림 정예
const ELITE_3D := preload("res://data/enemies/waegun_captain.tres")
const MID_3D := preload("res://data/enemies/fg_clan_chief.tres")  # 자료에 고해상 값이 없는 3D 중장 (설정 값 × 배율)
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const GRUNT := preload("res://data/enemies/waegun_soldier.tres")
const S20 := 1.09 * 2.0
const HANSAN_3D := ["waegun_captain", "waegun_elite", "waegun_gunner_captain", "waegun_drummer"]


func after_test() -> void:
	HitRecordLog.force = false
	GameSettings.test_toggles.erase("commander_look")
	TestToggles.restore_all()
	CommanderSize._data = null
	Warm.clear_current()


func _set_now(now: bool) -> void:
	HitRecordLog.force = true
	GameSettings.test_toggles["commander_look"] = 1 if now else 0
	TestToggles.apply()


func _spawn(d: EnemyData) -> Enemy:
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
	var e: Enemy = sp.spawn_at(d, Vector2.ZERO)
	e.set_physics_process(false)
	return e


func test_tier_mults_by_grade() -> void:
	assert_float(CommanderSize.tier(ELITE)).is_equal(1.07)
	assert_float(CommanderSize.tier(ELITE_3D)).is_equal(1.07)
	assert_float(CommanderSize.tier(MID_3D)).is_equal(1.08)
	assert_float(CommanderSize.tier(BOSS)).is_equal(1.0)  # 대장 그대로
	assert_float(CommanderSize.tier(GRUNT)).is_equal(1.0)  # 졸병 그대로
	assert_float(CommanderSize.look(ELITE)).is_equal_approx(ELITE.art_scale * 1.07, 0.0001)
	assert_float(CommanderSize.look(BOSS)).is_equal_approx(BOSS.art_scale, 0.0001)


## 그림만 커지고 몸 판정·속도·공격 닿는 거리는 '지금'과 같다.
func test_art_grows_but_hitbox_stays() -> void:
	var big := _spawn(ELITE)
	var art_big := big.art_mult
	var hit_big := big.body_radius * big.size_mult
	var speed_big := big.move_speed
	var reach_big := big.data.patterns.map(func(a: EnemyAttackData) -> float: return a.radius + a.length) if big.data.patterns else []
	big.free()
	_set_now(true)
	var now := _spawn(ELITE)
	assert_float(art_big).is_equal_approx(now.art_mult * 1.07, 0.0001)
	assert_float(now.art_mult).is_equal_approx(ELITE.art_scale, 0.0001)
	assert_float(hit_big).is_equal_approx(now.body_radius * now.size_mult, 0.0001)
	assert_float(speed_big).is_equal_approx(now.move_speed, 0.0001)
	var reach_now := now.data.patterns.map(func(a: EnemyAttackData) -> float: return a.radius + a.length) if now.data.patterns else []
	assert_array(reach_big).is_equal(reach_now)
	now.free()


## 3D 정예·중장은 render_scale도 같은 몫 (1/32 올림): S20 늘림이 1.25 이하 그대로.
func test_3d_stays_sharp() -> void:
	for id: String in HANSAN_3D:
		var e: EnemyData = load("res://data/enemies/%s.tres" % id)
		var d := EnemySprite3D.live_data(e)
		var mid := Enemy.ai_data().mid_boss_size_mult if MidBossArt.is_mid(e) else 1.0
		var stretch := e.sprite_scale * mid * CommanderSize.look(e) * S20 / d.render_scale
		assert_float(stretch).override_failure_message(id).is_less_equal(1.25)
		assert_float(d.render_scale).override_failure_message(id).is_greater(e.hires_render_scale)
	var l := load(EnemySprite3D.data_path(MID_3D.id)) as Live3DHeroData
	assert_float(EnemySprite3D.live_data(MID_3D).render_scale).is_equal(ceilf(l.render_scale * 1.08 * 32.0 - 0.001) / 32.0)
	assert_float(EnemySprite3D.live_data(BOSS).render_scale).is_equal(BOSS.hires_render_scale)  # 대장 그대로


func test_now_switch_turns_it_off() -> void:
	_set_now(true)
	assert_float(CommanderSize.tier(ELITE)).is_equal(1.0)
	assert_float(CommanderSize.tier(MID_3D)).is_equal(1.0)
	assert_float(CommanderSize.look(ELITE)).is_equal_approx(ELITE.art_scale, 0.0001)
	assert_float(EnemySprite3D.live_data(ELITE_3D).render_scale).is_equal(ELITE_3D.hires_render_scale)
	var l := load(EnemySprite3D.data_path(MID_3D.id)) as Live3DHeroData
	assert_float(EnemySprite3D.live_data(MID_3D).render_scale).is_equal(l.render_scale)
