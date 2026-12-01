extends GdUnitTestSuite
## 판 안 패: 숨은 % → 보이는 효과 (사용자 2026-12-01 "속도나 효과는 얼마든지, 보이지도 않는 공격력·방어력은 올릴 필요 없어",
## build/plan/inrun_visible_cards.md). 기술 피해 % → +1타·갈래·멈춤, 기본 공격 % → 공격 속도, 강건 → 막기,
## 경지 오름 % → 공격 속도 + 보이는 회복, 속도 패 3겹, 맨 위 모습 단계는 판 안 경지 15부터.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
## 숨은 % 로 보는 속성 (일반 패·경지 오름에 있으면 안 된다).
const HIDDEN := [&"damage", &"melee_damage", &"ranged_damage", &"max_damage", &"combo_finisher_mult", &"max_hp",
	&"damage_per_hit", &"counter_damage"]
## 속도만 바꾸는 패 (풀벌레 빠른 붓은 물기 +1이 섞여 2겹 그대로 — test_critter_spread).
const SPEED := [&"haeil_fast", &"dash_breath", &"swift", &"bolt_fast", &"jeong_quick", &"star_fast",
	&"blade", &"letters", &"brush"]


func after_test() -> void:
	SkillGrowthData.top_open = false


func _hero(id: String) -> HeroData:
	return ResourceLoader.load("res://data/heroes/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData


func _player(h: HeroData) -> Player:
	var p: Player = auto_free(Player.new())
	var hp := Health.new()
	hp.name = "Health"
	p.add_child(hp)
	p.hero = h
	add_child(p)
	p.set_physics_process(false)
	return p


func test_no_hidden_percent_in_cards_or_level_up() -> void:
	for id in HEROES:
		var h := _hero(id)
		for u: UpgradeDef in h.upgrade_pool.upgrades + [h.level_up]:
			for m: StatMod in u.mods:
				assert_bool(HIDDEN.has(m.property)).override_failure_message("%s %s %s" % [id, u.id, m.property]).is_false()


func test_speed_cards_stack_three() -> void:
	for id in HEROES:
		for u: UpgradeDef in _hero(id).upgrade_pool.upgrades:
			if SPEED.has(u.id):
				assert_int(u.max_stacks).override_failure_message("%s %s" % [id, u.id]).is_equal(3)


func test_extra_beat_keeps_damage_per_hit() -> void:
	# 뇌진격 거듭 울림: 2타 → 3타, 총 피해 30 → 45 (한 타 피해 그대로 — 나눠 치는 총 피해만 늘면 한 타가 약해진다).
	var h := _hero("gwanggaeto")
	var p := _player(h)
	var b := RunBuild.new()
	b.begin(p, null, null)
	var tap := b.hero.kit.tap
	var beats0: int = tap.get(&"beats")
	var dmg0: int = tap.get(&"damage")
	var card: UpgradeDef = h.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"quake_heavy")[0]
	assert_bool(b.apply(card)).is_true()
	assert_int(tap.get(&"beats")).is_equal(beats0 + 1)
	assert_int(tap.get(&"damage")).is_equal(roundi(dmg0 * float(beats0 + 1) / beats0))
	b.apply(card)
	assert_int(tap.get(&"beats")).is_equal(beats0 + 2)
	assert_int(tap.get(&"damage")).is_equal(roundi(roundi(dmg0 * float(beats0 + 1) / beats0) * float(beats0 + 2) / (beats0 + 1)))


func test_guard_blocks_once_and_refills() -> void:
	var h := _hero("yi_sun_sin")
	var p := _player(h)
	var b := RunBuild.new()
	b.begin(p, null, null)
	var card: UpgradeDef = h.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"vitality")[0]
	b.apply(card)
	var g := p.get_node(PlayerGuard.NODE_NAME) as PlayerGuard
	assert_int(g.z_index).is_equal(0)  # −1이면 바닥(Arena, z 0)에 가려 안 보인다 (검토 2026-12-01)
	assert_int(g.get_index()).is_equal(0)  # 영웅의 첫 자식 = 몸 아래
	g._sync()
	assert_int(g.left).is_equal(1)
	var full := p.health.current
	# 막은 공격은 맞음이 아니다: apply_hit false → 적 공격은 MISSED (당기기·밀기·묶기 같은 제어가 안 걸림, 통합 검토 2026-12-01)
	assert_bool(p.apply_hit(30)).is_false()
	assert_int(p.health.current).is_equal(full)  # 막았다
	assert_int(g.left).is_equal(0)
	p._skill_invuln = 0.0
	assert_bool(p.apply_hit(30)).is_true()
	assert_int(full - p.health.current).is_equal(30)  # 깨진 뒤엔 맞는다
	g.refill()
	assert_int(g.left).is_equal(1)  # 숨 고르기마다 다시


func test_blocked_enemy_attack_is_a_miss_without_control() -> void:
	# 우두머리 당기기를 막기로 막으면 끌려가지 않는다: EnemyAttack이 MISSED를 돌려 control()이 안 불린다.
	var h := _hero("yi_sun_sin")
	var p := _player(h)
	var b := RunBuild.new()
	b.begin(p, null, null)
	b.apply(h.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"vitality")[0])
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SHOCKWAVE
	d.radius = 200.0
	d.damage = 20
	var a := EnemyAttack.new(d, 1.0)
	a.aim_origin = p.global_position
	var full := p.health.current
	assert_int(a.strike(p)).is_equal(EnemyAttack.Result.MISSED)
	assert_int(p.health.current).is_equal(full)


func test_hero_boss_mult_only_for_real_bosses() -> void:
	# 0.4.5 우두머리 배율을 다시 맞춘 것이 중간 우두머리·정예(boss_feel)에 번지지 않게: 그쪽은 mid_boss_hp_mult.
	var gw := _hero("gwanggaeto")
	var boss := EnemyData.new()
	boss.is_boss = true
	var mid := EnemyData.new()
	mid.boss_feel = BossFeelData.new()
	assert_float(BossHpScale.mult(boss, gw)).is_equal_approx(gw.boss_hp_mult, 0.001)
	assert_float(BossHpScale.mult(mid, gw)).is_equal_approx(gw.mid_boss_hp_mult, 0.001)
	assert_float(gw.mid_boss_hp_mult).is_greater(0.0)


func test_level_heal_and_top_stage_from_15() -> void:
	var r := load("res://data/runs/level_rules.tres") as LevelRules
	assert_float(r.level_heal).is_greater(0.0)
	assert_int(r.top_stage_level).is_equal(15)
	assert_int(r.stats_every).is_equal(0)  # 경지 오름은 능력치를 안 올린다 (공격 속도도 패로만, 사용자 2026-12-01)
	for id in HEROES:
		assert_array(_hero(id).level_up.mods).override_failure_message(id).is_empty()
	var p := _player(_hero("sejong"))
	p.health.damage(50)
	var before := p.health.current
	RunLevels._heal(p, r.level_heal)
	assert_int(p.health.current - before).is_equal(roundi(p.health.max * r.level_heal))
