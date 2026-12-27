extends GdUnitTestSuite
## 아스트라 test/32 읽기 결함 중 순신 여섯 (12-27): 긴 칼바람·미는 물살·부서지는 용·물결 탄 칼바람·울돌목의 용·구역 넘긴 뒤 짝패.

var _old_mode := 0


func before_test() -> void:
	_old_mode = SkillGrowthData.mode
	SkillGrowthData.mode = -1


func after_test() -> void:
	SkillGrowthData.mode = _old_mode


func _storm(level: int) -> BladeStormSkill:
	var d := BladeStormSkill.new()
	d.radius = 330.0
	d.cone_deg = 200.0
	d.stage_reach = PackedFloat32Array([261, 300, 345, 395, 450])
	d.stage_deg = PackedFloat32Array([200, 180, 160, 145, 130])
	d.vfx_level = level
	return d


# 1. 긴 칼바람: 성장표가 카드의 닿는 끝·각을 지우지 않는다.
func test_long_card_keeps_its_reach_on_top_of_the_table() -> void:
	var lvl := SkillRows.level_for(SkillRows.full(), SkillRows.full())
	var plain := BladeStormStages.apply(_storm(lvl))
	var d := _storm(lvl)
	d.reach_add = 75.0
	d.cone_k = 0.32
	d.line_k = 1
	var c := BladeStormStages.apply(d)
	assert_float(c.radius).is_greater(plain.radius)  # 변형이 완성보다 길다
	assert_float(c.cone_deg).is_less(plain.cone_deg)
	assert_float(c.line_len).is_greater_equal(c.radius)  # 막타가 340에서 끊기지 않는다


func test_spread_card_widens_the_cone_over_the_table() -> void:
	var lvl := SkillRows.level_for(SkillRows.full(), SkillRows.full())
	var plain := BladeStormStages.apply(_storm(lvl))
	var d := _storm(lvl)
	d.cone_add = 80.0
	assert_float(BladeStormStages.apply(d).cone_deg).is_equal_approx(plain.cone_deg + 80.0, 0.01)


func test_long_card_data_uses_the_new_properties() -> void:
	var pool := load("res://data/upgrades/yi_sun_sin_major.tres") as UpgradePool
	var lance: UpgradeDef = pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"major_lance")[0]
	var props := lance.mods.map(func(m: StatMod) -> StringName: return m.property)
	assert_bool(props.has(&"reach_add") and props.has(&"cone_k")).is_true()
	assert_bool(props.has(&"radius") or props.has(&"cone_deg")).is_false()


# 2. 미는 물살: 파도격이 '마지막 벰만 민다'고 걸어 둔 동안은 밀지 않는다.
class SpyTide extends BranchRuleTide:
	var pushes := 0

	func push(_ctx: SkillContext, _en: Enemy, _dmg: int) -> bool:
		pushes += 1
		return false


func test_tide_does_not_push_while_pado_holds_the_push() -> void:
	var rule := SpyTide.new()
	rule.skills = [&"pado"] as Array[StringName]
	var ctx := SkillContext.new()
	ctx.player = auto_free(Player.new())
	var sk := PadoSkill.new()
	sk.id = &"pado"
	ctx.skill = sk
	rule.on_hit(ctx, null, 10)
	assert_int(rule.pushes).is_equal(1)  # 걸려 있지 않으면 민다
	ctx.set_meta(PadoSkill.HOLD_PUSH, true)
	rule.on_hit(ctx, null, 10)
	assert_int(rule.pushes).is_equal(1)  # 걸려 있으면 안 민다
	ctx.remove_meta(PadoSkill.HOLD_PUSH)
	rule.on_hit(ctx, null, 10)
	assert_int(rule.pushes).is_equal(2)  # 마지막 벰은 민다


# 7. 물결 탄 칼바람: 카드가 얹힌 칼바람을 베끼지 않고 0장 칼바람을 부른다.
func test_called_blade_storm_is_the_zero_card_one() -> void:
	var base := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var b := RunBuild.new()
	b.hero = base.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var wide: UpgradeDef = b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == &"wide" and u.weight > 0.0 and u.mods[0].target == &"charge")[0]
	b.apply(wide)  # 칼바람 넓게 한 장: 현재 기술은 커졌다
	var eff := b.hero.upgrade_pool.synergies.filter(func(s: SynergyDef) -> bool: return s.id == &"yi_pair_wave")[0].effect as SynergyCall
	var ctx := SkillContext.new()
	ctx.player = auto_free(Player.new())
	ctx.player.hero = b.hero
	ctx.player.set_meta(RunBuild.META_BASE_HERO, base)
	ctx.skill = b.hero.kit.dash
	var zero := eff.zero_card(ctx, b.hero.kit.charge) as BladeStormSkill
	var raw := BladeStormStages.apply(SkillGrowthData.get_default().scaled_def(base.kit.charge.duplicate()) as BladeStormSkill)
	assert_float(zero.radius).is_equal_approx(raw.radius, 0.01)  # 0장 크기 (넓게 한 장의 크기가 아니다)
	assert_int(zero.vfx_level).is_equal(base.kit.charge.vfx_level)
	assert_int(zero.line_k).is_equal(0)
	assert_object(b.hero.kit.charge).is_not_same(base.kit.charge)  # 원본은 그대로


# 9. 울돌목의 용: 헛반격에는 안 나가고 3초 쉼도 안 먹는다.
func test_dragon_waits_for_a_real_hit() -> void:
	var b := RunBuild.new()
	b.hero = (load("res://data/heroes/yi_sun_sin.tres") as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var eff := b.hero.upgrade_pool.synergies.filter(func(s: SynergyDef) -> bool: return s.id == &"yi_pair_dragon")[0].effect as SynergyDragonCoil
	var ctx := SkillContext.new()
	ctx.player = auto_free(Player.new())
	ctx.player.hero = b.hero
	ctx.skill = b.hero.kit.counter
	eff.after_cast(ctx, SkillRun.instant(0))
	assert_bool(ctx.player.has_meta(SynergyDragonCoil.KEY)).is_false()  # 헛반격: 쉼도 안 먹는다
	eff.after_cast(ctx, SkillRun.instant(2))
	assert_bool(ctx.player.has_meta(SynergyDragonCoil.KEY)).is_true()


func test_dragon_hits_only_inside_the_drawn_arc() -> void:
	var eff := SynergyDragonCoil.new()
	var half := deg_to_rad(eff.arc_deg) * 0.5
	var stand := Vector2(100, 100)
	var t: Enemy = auto_free(Enemy.new())
	t.global_position = stand + Vector2.RIGHT * 100.0
	assert_bool(eff._inside(t, stand, Vector2.RIGHT, half)).is_true()
	t.global_position = stand + Vector2.LEFT * 100.0  # 용이 안 지나가는 뒤쪽 빈 각 (330도 밖)
	assert_bool(eff._inside(t, stand, Vector2.RIGHT, half)).is_false()
	t.global_position = stand + Vector2.RIGHT * 900.0  # 달아났다
	assert_bool(eff._inside(t, stand, Vector2.RIGHT, half)).is_false()


# 10. 구역을 넘기면 기다리는 짝패 칼바람도 그만두고, 불린 기술의 끝 알림은 따로 안 낸다.
func test_zone_cancel_stops_a_waiting_echo() -> void:
	var ctx := SkillContext.new()
	ctx.player = auto_free(Player.new())
	var run := SynergyEcho.EchoRun.new(ctx, BladeStormSkill.new(), 1.0, 0.45)
	assert_int(run.announce_hits).is_equal(0)
	var runs := SkillRuns.new()
	runs.add(SkillCaster.Slot.DASH, run)
	assert_int(runs.size()).is_equal(1)
	runs.cancel()
	assert_int(runs.size()).is_equal(0)
	assert_bool(run.cancelled).is_true()
	assert_bool(run.unfired()).is_false()  # 파도격 쿨타임을 돌려주지 않는다


# 판을 다시 시작하거나 영웅을 바꾸면 원본 이름표도 그 영웅 것으로 바뀐다 (지난 판·다른 영웅의 0장 기술이 남지 않는다).
func test_base_hero_meta_follows_each_run_start() -> void:
	var yi := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var sejong := load("res://data/heroes/sejong.tres") as HeroData
	var p: Player = auto_free(Player.new())
	var b := RunBuild.new()
	p.hero = yi
	b.begin(p, null, null)
	assert_object(p.get_meta(RunBuild.META_BASE_HERO)).is_same(yi)
	assert_object(p.hero).is_not_same(yi)  # 판 안은 사본
	p.hero = sejong
	b.begin(p, null, null)
	assert_object(p.get_meta(RunBuild.META_BASE_HERO)).is_same(sejong)


class FakeWorld extends Node:
	var spawner: EnemySpawner


# 구역을 넘기면 늦게 치는 짝패 칼바람은 그만두고 (CastLife.over), 시전 때의 구역 번호를 쥔다.
func test_late_echo_drops_after_zone_hop() -> void:
	var w: FakeWorld = auto_free(FakeWorld.new())
	w.spawner = auto_free(EnemySpawner.new())
	var ctx := SkillContext.new()
	ctx.player = auto_free(Player.new())
	ctx.world = w
	var gen := CastLife.zone_of(ctx)
	var run := SynergyEcho.EchoRun.new(ctx, BladeStormSkill.new(), 1.0, 0.45)
	w.spawner.zone_gen += 1
	assert_int(CastLife.zone_of(ctx)).is_equal(gen + 1)  # 구역 번호가 바뀐다
	assert_bool(CastLife.over(ctx, gen)).is_true()
	assert_bool(run.tick(0.1)).is_true()  # 기다리던 짝패가 새 구역에서 나오지 않는다
	assert_bool(run.cancelled).is_true()


# 긴 칼바람 그림: 날아가는 초승달의 각은 줄로 좁힌 부채각이 아니라 완성과 같은 각, 막타의 현은 맞는 줄 폭 그대로 (작은 조각이 되지 않는다).
func test_long_blade_crescent_keeps_the_completion_arc() -> void:
	var s := BladeStormSkill.new()
	s.look = BladeStormLook.new()
	s.look.crescent = YiCrescentData.new()
	s.cone_deg = 130.0 * 0.32
	s.cone_k = 0.32
	s.radius = 525.0
	var done := minf(130.0 * s.look.crescent.last_arc_k, s.look.crescent.last_max_deg)
	assert_float(BladeLineFly.arc_deg(s)).is_equal_approx(done, 0.01)
	var chord := 2.0 * (BladeLineFly.visible_width(s) / (2.0 * sin(deg_to_rad(done) * 0.5))) * sin(deg_to_rad(done) * 0.5)
	assert_float(chord).is_equal_approx(BladeLineFly.visible_width(s), 0.01)


# 긴 칼바람 앞 칼질: 획의 현이 그 자리에서 실제로 맞는 부채 폭의 0.7~0.9배 (짧은 조각이 아니다). 완성(부채)은 그대로.
func test_long_blade_front_cuts_fill_the_hit_width() -> void:
	var s := BladeStormSkill.new()
	s.look = BladeStormLook.new()
	s.look.crescent = YiCrescentData.new()
	s.look.crescent.cut = BladeCutData.new()
	s.radius = 525.0
	s.cone_deg = 41.6
	s.line_k = 1
	for k in 3:
		var p := YiCrescentFx.place(s, Vector2.ZERO, Vector2.RIGHT, k)
		var chord := ((p[1] as Vector2) - (p[0] as Vector2)).length()
		var width := 2.0 * 525.0 * s.look.crescent.reach_k[k % s.look.crescent.reach_k.size()] * tan(deg_to_rad(41.6) * 0.5)
		assert_float(chord).is_greater_equal(width * 0.7)
		assert_float(chord).is_less_equal(width * 0.95)


# 울돌목 첫 벰이 빗나가고 뒤 벰이 맞으면, 그 첫 실제 명중에서 한 번만 용이 나간다.
func test_dragon_starts_on_the_first_real_hit_after_a_miss() -> void:
	var b := RunBuild.new()
	b.hero = (load("res://data/heroes/yi_sun_sin.tres") as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var eff := b.hero.upgrade_pool.synergies.filter(func(s: SynergyDef) -> bool: return s.id == &"yi_pair_dragon")[0].effect as SynergyDragonCoil
	var ctx := SkillContext.new()
	ctx.player = auto_free(Player.new())
	ctx.player.hero = b.hero
	ctx.skill = b.hero.kit.counter
	eff.after_cast(ctx, SkillRun.instant(0))
	assert_bool(ctx.player.has_meta(SynergyDragonCoil.KEY)).is_false()
	eff.on_hit(SkillContext.new(), null, 1)  # 다른 시전의 명중은 상관없다
	assert_bool(ctx.player.has_meta(SynergyDragonCoil.KEY)).is_false()
	eff.on_hit(ctx, null, 1)
	assert_bool(ctx.player.has_meta(SynergyDragonCoil.KEY)).is_true()
	assert_bool(ctx.player.has_meta(SynergyDragonCoil.PENDING)).is_false()


# 물길(4초)은 남긴 구역을 넘기면 낡은 것으로 친다: 옛 자리 띠도 새 구역 적도 안 친다.
func test_water_path_goes_stale_after_a_zone_hop() -> void:
	var fw: FakeWorld = auto_free(FakeWorld.new())
	fw.spawner = auto_free(EnemySpawner.new())
	var ctx := SkillContext.new()
	ctx.player = auto_free(Player.new())
	ctx.world = fw
	var w: YiWaterPath = auto_free(YiWaterPath.new())
	w._ctx = ctx
	w.gen = CastLife.zone_of(ctx)
	fw.spawner.zone_gen += 1
	assert_bool(w.stale()).is_true()


# 그림자 베기: 대장·정예가 길 옆(졸병 떼 너머)에 있으면 그쪽을 먼저 고른다. 없으면 가장 센 졸병.
func test_shade_prefers_a_commander_beside_the_path() -> void:
	var scene := load("res://scenes/enemy.tscn") as PackedScene
	var mk := func(pos: Vector2, hp: int, elite: bool) -> Enemy:
		var e: Enemy = scene.instantiate()
		e.data = (load("res://data/enemies/heavy.tres") as EnemyData).duplicate()
		e.data.is_elite = elite
		add_child(auto_free(e))
		e.set_physics_process(false)
		e.global_position = pos
		e.health.max = hp
		return e
	var grunt: Enemy = mk.call(Vector2(300, 0), 500, false)
	var big: Enemy = mk.call(Vector2(320, 180), 100, true)  # 길에서 180px 옆, 체력은 더 낮아도 정예
	var p := HeroShade.plan(Vector2.ZERO, Vector2.RIGHT, 300.0, 90.0, Vector2(300, 0), [grunt, big])
	assert_object(p[1]).is_same(big)
	var q := HeroShade.plan(Vector2.ZERO, Vector2.RIGHT, 300.0, 90.0, Vector2(300, 0), [grunt])
	assert_object(q[1]).is_same(grunt)


# 4. 다른 기술이 0명으로 시작해도 반격의 대기표를 덮지 않는다.
func test_other_skill_does_not_overwrite_the_dragon_pending() -> void:
	var b := RunBuild.new()
	b.hero = (load("res://data/heroes/yi_sun_sin.tres") as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var eff := b.hero.upgrade_pool.synergies.filter(func(s: SynergyDef) -> bool: return s.id == &"yi_pair_dragon")[0].effect as SynergyDragonCoil
	var counter := SkillContext.new()
	counter.player = auto_free(Player.new())
	counter.player.hero = b.hero
	counter.skill = b.hero.kit.counter
	eff.after_cast(counter, SkillRun.instant(0))
	var other := SkillContext.new()
	other.player = counter.player
	other.skill = b.hero.kit.dash
	eff.after_cast(other, SkillRun.instant(0))
	assert_object(counter.player.get_meta(SynergyDragonCoil.PENDING)).is_same(counter)
	eff.on_hit(counter, null, 1)
	assert_bool(counter.player.has_meta(SynergyDragonCoil.KEY)).is_true()


# 10. 날아가는 막타: 맞는 때 계산(_pierce)이 그린 반경(_fly)과 같은 반경을 쓴다 (긴 칼바람은 s.radius*FINAL_K가 아니다).
func test_line_fly_pierce_uses_the_drawn_radius() -> void:
	var s := BladeStormSkill.new()
	s.look = BladeStormLook.new()
	s.look.crescent = YiCrescentData.new()
	s.cone_deg = 130.0 * 0.32
	s.cone_k = 0.32
	s.radius = 525.0
	var drawn := BladeLineFly.final_radius(s)
	assert_float(2.0 * drawn * sin(deg_to_rad(BladeLineFly.arc_deg(s)) * 0.5)).is_equal_approx(BladeLineFly.visible_width(s), 0.01)
	assert_float(absf(drawn - s.radius * BladeLineFly.FINAL_K)).is_greater(1.0)  # 옛 계산과 다르다
