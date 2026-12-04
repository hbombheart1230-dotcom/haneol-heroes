extends GdUnitTestSuite
## 강화 패 짝 (SynergyDef): 두 패를 다 가져야 켜지고, 순신 견본 "젖은 바다" — 파도격에 젖은 적에게 해일검기 1.5배.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const YI := preload("res://data/heroes/yi_sun_sin.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const WET := preload("res://data/upgrades/synergies/yi_sun_sin_wet.tres")


func before_test() -> void:
	SynergyState.level = 1  # 어려움 판으로 (짝패는 SynergyDef.min_level부터, 지금 데이터는 보통부터)


func after_test() -> void:
	SynergyState.reset()
	SynergyState.level = 0
	SkillHitStop.reset()
	GameTime.reset()
	EnemyAttack.clock = Callable()


func _pick(id: StringName) -> UpgradeDef:
	for u in YI.upgrade_pool.upgrades:
		if u.id == id:
			return u
	return null


func _enemy() -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.health.max = 99999
	e.health.current = 99999
	return e


func _ctx(skill_id: StringName) -> SkillContext:
	var ctx := SkillContext.new()
	ctx.hit_stop_enabled = false
	ctx.skill = SkillDef.new()
	ctx.skill.id = skill_id
	return ctx


func _dealt(en: Enemy, skill_id: StringName, dmg: int) -> int:
	var before := en.health.current
	_ctx(skill_id).hit(en, dmg, false)
	return before - en.health.current


func test_pool_carries_wet_synergy_needing_both_cards() -> void:
	assert_bool(YI.upgrade_pool.synergies.has(WET)).is_true()
	assert_bool(WET.met({&"pado_more": 1})).is_false()
	assert_bool(WET.met({&"haeil_big": 2})).is_false()
	assert_bool(WET.met({&"pado_more": 1, &"haeil_big": 1})).is_true()
	assert_bool(_pick(&"pado_more") != null and _pick(&"haeil_big") != null).is_true()


func test_run_build_turns_synergy_on_only_with_both() -> void:
	var b := RunBuild.new()
	b.hero = YI.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as HeroData
	SynergyState.reset()
	b.apply(_pick(&"pado_more"))
	assert_bool(SynergyState.is_active(&"yi_wet_tide")).is_false()
	b.apply(_pick(&"haeil_big"))
	assert_bool(SynergyState.is_active(&"yi_wet_tide")).is_true()
	b.begin(null, null, null)  # 다음 판: 비운다
	assert_bool(SynergyState.is_active(&"yi_wet_tide")).is_false()


func test_wet_enemy_takes_more_haeil_damage() -> void:
	var en := _enemy()
	await get_tree().process_frame
	SynergyState.refresh(YI.upgrade_pool, {&"pado_more": 1, &"haeil_big": 1})
	var plain := _dealt(en, &"haeil", 40)  # 젖기 전
	assert_int(plain).is_greater(0)
	assert_bool(WET.effect.marked(en)).is_false()
	_dealt(en, &"pado", 10)  # 파도격에 맞아 젖음
	assert_bool(WET.effect.marked(en)).is_true()
	var wet := _dealt(en, &"haeil", 40)
	assert_float(float(wet) / plain).is_equal_approx(1.5, 0.05)
	assert_int(_dealt(en, &"haeryong", 40)).is_equal(plain)  # 다른 기술은 그대로


func test_no_bonus_without_synergy() -> void:
	var en := _enemy()
	await get_tree().process_frame
	var plain := _dealt(en, &"haeil", 40)
	_dealt(en, &"pado", 10)
	assert_bool(WET.effect.marked(en)).is_false()
	assert_int(_dealt(en, &"haeil", 40)).is_equal(plain)


## 짝패 시계는 적 공격 시계를 따른다 (시뮬·자동 조작은 판 시각, 게임은 실제 시각): 표식 4초는 판 시각으로 4초 (sim_parity_12-03 #1).
func test_mark_clock_follows_game_clock() -> void:
	var t := [100.0]
	EnemyAttack.clock = func() -> float: return t[0]
	assert_float(SynergyMark.now()).is_equal(100.0)
	var e := auto_free(ENEMY_SCENE.instantiate()) as Enemy
	var mark := SynergyMark.new()
	mark.mark_tag = &"clock_test"
	mark.mark_time = 4.0
	e.set_meta(mark._key(), SynergyMark.now() + mark.mark_time)
	assert_bool(mark.marked(e)).is_true()
	t[0] = 103.9
	assert_bool(mark.marked(e)).is_true()
	t[0] = 104.1
	assert_bool(mark.marked(e)).override_failure_message("판 시각 4초가 지나면 표식이 꺼진다").is_false()
	EnemyAttack.clock = Callable()
	assert_float(absf(SynergyMark.now() - Time.get_ticks_msec() / 1000.0)).is_less(0.05)  # 게임: 실제 시각 그대로
