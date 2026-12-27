extends GdUnitTestSuite
## C4 강화 패 짝 (광개토·세종·사임당, 표식 짝): 짝의 패가 그 영웅 패 묶음에 있고, 표식·더 센 기술이 그 영웅의
## 실제 기술 id이며, 표식 있는 적에게만 더 센 피해가 들어간다 (모든 기술 피해는 SkillContext.hit을 지난다).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const PAIRS := {
	"gwanggaeto": "res://data/upgrades/synergies/gwanggaeto_shock.tres",
	"sejong": "res://data/upgrades/synergies/sejong_starlit.tres",
	"shin_saimdang": "res://data/upgrades/synergies/shin_saimdang_inked.tres",
}


func before_test() -> void:
	SynergyState.level = 1  # 어려움 판으로 (짝패는 SynergyDef.min_level부터, 지금 데이터는 보통부터)


func after_test() -> void:
	BossBreak.DATA.set("enabled", true)
	SynergyState.reset()
	SynergyState.level = 0
	SkillHitStop.reset()
	GameTime.reset()


func _skill_ids(h: HeroData) -> Array[StringName]:
	var ids: Array[StringName] = []
	for d in [h.kit.tap, h.kit.dash, h.kit.charge, h.kit.counter]:
		if d:
			ids.append(d.id)
	return ids


func _dealt(en: Enemy, skill_id: StringName, dmg: int) -> int:
	var ctx := SkillContext.new()
	ctx.hit_stop_enabled = false
	ctx.skill = SkillDef.new()
	ctx.skill.id = skill_id
	var before := en.health.current
	ctx.hit(en, dmg, false)
	return before - en.health.current


func test_each_pair_fits_its_hero() -> void:
	for hero_id: String in PAIRS:
		var h: HeroData = load("res://data/heroes/%s.tres" % hero_id)
		var syn: SynergyDef = load(PAIRS[hero_id])
		var card_ids: Array[StringName] = []
		for u in h.upgrade_pool.upgrades:
			card_ids.append(u.id)
		assert_int(syn.needs.size()).is_equal(2)
		for n in syn.needs:
			assert_bool(card_ids.has(n)).override_failure_message("%s %s" % [hero_id, n]).is_true()
		var m := syn.effect as SynergyMark
		var ids := _skill_ids(h)
		assert_bool(ids.has(m.mark_skill)).override_failure_message("%s mark %s" % [hero_id, m.mark_skill]).is_true()
		assert_bool(ids.has(m.bonus_skill)).override_failure_message("%s bonus %s" % [hero_id, m.bonus_skill]).is_true()
		assert_float(m.bonus_mult).is_between(1.3, 1.5)
		assert_float(syn.partner_weight).is_between(1.2, 1.5)
		assert_bool(m.color.r > 0.6 and m.color.g > 0.6).override_failure_message(hero_id).is_true()  # 붉은 인주 아님


func test_marked_enemy_takes_more_only_from_bonus_skill() -> void:
	for hero_id: String in PAIRS:
		SynergyState.reset()
		var h: HeroData = load("res://data/heroes/%s.tres" % hero_id)
		var syn: SynergyDef = load(PAIRS[hero_id])
		var m := syn.effect as SynergyMark
		var en: Enemy = ENEMY_SCENE.instantiate()
		en.data = SOLDIER
		add_child(auto_free(en))
		en.set_physics_process(false)
		en.health.max = 99999
		en.health.current = 99999
		var stacks := {}
		for n in syn.needs:
			stacks[n] = 1
		SynergyState.refresh(_with(h, syn), stacks)
		var plain := _dealt(en, m.bonus_skill, 40)
		_dealt(en, m.mark_skill, 5)
		assert_bool(m.marked(en)).override_failure_message(hero_id).is_true()
		assert_float(float(_dealt(en, m.bonus_skill, 40)) / plain).is_equal_approx(m.bonus_mult, 0.05)
		var other := m.mark_skill  # 표식 기술 자체는 더 세지지 않는다
		assert_int(_dealt(en, other, 40)).is_equal(plain)


func _enemy(pos: Vector2, data: EnemyData = SOLDIER) -> Enemy:
	var en: Enemy = ENEMY_SCENE.instantiate()
	en.data = data
	add_child(auto_free(en))
	en.set_physics_process(false)
	en.health.max = 99999
	en.health.current = 99999
	en.global_position = pos
	return en


## 짝은 30 두 줄 셈에서 자료로 꺼 둠: 짝 자체는 켠 묶음으로 본다.
func _with(h: HeroData, syn: SynergyDef) -> UpgradePool:
	var pool := h.upgrade_pool.duplicate() as UpgradePool
	var on: Array[SynergyDef] = [syn]
	pool.synergies = on
	return pool


func _on(hero_id: String, path: String) -> SynergyDef:
	var h: HeroData = load("res://data/heroes/%s.tres" % hero_id)
	var syn: SynergyDef = load(path)
	var stacks := {}
	for n in syn.needs:
		stacks[n] = 1
	SynergyState.refresh(_with(h, syn), stacks)
	return syn


## 땅울림 마무리: 이미 기절한 적이 반경 안에 있을 때만 여진 (큰 변형 여진이 있으면 더하지 않는다).
func test_rumble_aftershock_only_on_dazed() -> void:
	var gw: HeroData = load("res://data/heroes/gwanggaeto.tres")
	var syn := _on("gwanggaeto", "res://data/upgrades/synergies/gwanggaeto_aftershock.tres")
	var p: Player = auto_free(Player.new())
	var hp := Health.new()
	hp.name = "Health"
	p.add_child(hp)
	p.hero = gw
	add_child(p)
	var en := _enemy(Vector2(80, 0))
	var ctx := SkillContext.new()
	ctx.player = p
	ctx.world = self
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return [en]
	ctx.skill = gw.kit.tap
	assert_object(SynergyState.on_cast(ctx, 0.0)).is_null()  # 기절한 적 없음
	en.stun(1.0)
	var run := SynergyState.on_cast(ctx, 0.0) as QuakeSkill.AftershockRun
	assert_object(run).is_not_null()
	var a := syn.effect as SynergyAftershock
	assert_float(run.skill.aftershock_ratio).is_equal_approx(a.ratio, 0.001)
	assert_float(run.left).is_equal_approx(a.delay + (gw.kit.tap as QuakeSkill).land_delay(), 0.001)  # 뛰어 내리찍기: 착지부터 같은 간격
	var big := (gw.kit.tap as QuakeSkill).duplicate() as QuakeSkill
	big.aftershock_delay = 0.5  # 큰 변형 여진이 이미 있다
	ctx.skill = big
	assert_object(SynergyState.on_cast(ctx, 0.0)).is_null()


## 정오의 그림자: 느려진 적만 글자에 맞을 때 +0.3초, 최대 3초, 우두머리 절반.
func test_noon_extends_slow() -> void:
	BossBreak.DATA.set("enabled", false)  # 옛 우두머리 기절 규칙을 본다 (무력화 끔, after_test가 되돌림 — 새 규칙은 test_boss_break)
	_on("sejong", "res://data/upgrades/synergies/sejong_noon.tres")
	var en := _enemy(Vector2.ZERO)
	_dealt(en, &"jeongeum", 5)
	assert_float(en._slow_left).is_equal(0.0)  # 느려지지 않은 적은 그대로
	en.slow(0.5, 1.0)
	var before := en._slow_left
	_dealt(en, &"jeongeum", 5)
	assert_float(en._slow_left - before).is_equal_approx(0.3, 0.001)
	_dealt(en, &"meteor", 5)
	assert_float(en._slow_left - before).is_equal_approx(0.3, 0.001)  # 다른 기술은 늘리지 않는다
	for i in 20:
		_dealt(en, &"jeongeum", 5)
	assert_float(en._slow_left).is_equal_approx(3.0, 0.001)
	var boss := _enemy(Vector2.ZERO, load("res://data/enemies/boss_general.tres"))
	boss.slow(0.5, 1.0)
	var b0 := boss._slow_left
	_dealt(boss, &"jeongeum", 5)
	assert_float(boss._slow_left - b0).is_equal_approx(0.15, 0.001)


## 그림 속 먹: 화폭에 맞은 적 둘레에 피해 0 먹 웅덩이 하나 (식는 동안 더 안 생김), 느리게만 한다.
func test_ink_trap_spawns_slow_only_pool() -> void:
	_on("shin_saimdang", "res://data/upgrades/synergies/shin_saimdang_ink_trap.tres")
	var en := _enemy(Vector2(40, 0))
	var ctx := SkillContext.new()
	ctx.player = auto_free(Player.new())  # 웅덩이는 영웅이 서 있는 동안만 산다
	add_child(ctx.player)
	ctx.player.set_physics_process(false)
	ctx.world = self
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return [en]
	ctx.skill = SkillDef.new()
	ctx.skill.id = &"canvas"
	ctx.hit(en, 10, false)
	ctx.hit(en, 10, false)  # 조이기 둘째 타: 웅덩이를 쌓지 않는다
	var pools := get_children().filter(func(c: Node) -> bool: return c is DamageZone)
	assert_int(pools.size()).is_equal(1)
	var z := pools[0] as DamageZone
	assert_int(z.damage).is_equal(0)
	var hp := en.health.current
	z._physics_process(0.01)
	assert_int(en.health.current).is_equal(hp)  # 피해 없음
	assert_float(en._slow_left).is_greater(0.0)  # 느려짐만
	z.free()


## 한 타가 1인 물기에도 배율이 먹는다 (30 패 검토: 1 × 1.4가 늘 1로 반올림돼 대장 앞에서 짝이 하나도 안 먹던 것). 첫 타는 예전 반올림 그대로.
func test_small_hits_keep_the_bonus() -> void:
	var m := (load(PAIRS["shin_saimdang"]) as SynergyDef).effect as SynergyMark
	var ctx := SkillContext.new()
	ctx.skill = SkillDef.new()
	ctx.skill.id = m.bonus_skill
	var en: Enemy = auto_free(ENEMY_SCENE.instantiate())
	en.data = SOLDIER
	add_child(en)
	en.set_physics_process(false)
	en.set_meta(m._key(), SynergyMark.now() + 60.0)
	var sum := 0
	for i in 20:
		sum += m.adjust(ctx, en, 1)
	assert_int(sum).is_equal(28)
	en.remove_meta(m._carry_key())
	assert_int(m.adjust(ctx, en, 40)).is_equal(56)
