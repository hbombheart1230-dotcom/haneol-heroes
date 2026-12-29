extends GdUnitTestSuite
## 숏폼 연출 (사용자 2026-12-05): 풀벌레 A+C (그려지며 태어남·먹 꼬리·물 때 먹 꽃 + 무리 날아오름), 해시계 A+C (십이지 글자 + 먹 시계 바늘·가장자리 번짐·째깍).
## 그림·소리만이라 판정·피해 숫자는 그대로인지, 무리 연출이 쌓이지 않는지 본다.

const SA := "res://data/heroes/shin_saimdang.tres"
const SJ := "res://data/heroes/sejong.tres"


func after_test() -> void:
	CritterSwarm.reset()


func test_critter_numbers_unchanged_and_fx_on() -> void:
	var s := (load(SA) as HeroData).kit.tap as CritterSkill
	assert_int(s.damage).is_equal(5)
	assert_int(s.bites).is_equal(4)
	assert_float(s.reveal_time).is_greater(0.0)
	assert_int(s.trail_points).is_greater(0)
	assert_object(s.bite_vfx).is_not_null()
	assert_int(s.swarm_extra).is_between(2, 6)
	assert_float(s.swarm_time).is_less_equal(0.5)  # 4타가 자주 나와도 짧게
	assert_int(s.swarm_max_alive).is_equal(1)


func test_swarm_capped_and_frees() -> void:
	var s := (load(SA) as HeroData).kit.tap as CritterSkill
	var host := Node2D.new()
	add_child(auto_free(host))
	var a := CritterSwarm.spawn(host, Vector2.ZERO, s.butterfly_art, 4, 0.2, 100.0, 60.0, null, 1)
	assert_object(a).is_not_null()
	assert_int(CritterSwarm.alive()).is_equal(1)
	assert_object(CritterSwarm.spawn(host, Vector2.ZERO, s.butterfly_art, 4, 0.2, 100.0, 60.0, null, 1)).is_null()  # 상한
	for i in 30:
		if is_instance_valid(a):
			a._process(1.0 / 60.0)
	await await_idle_frame()
	assert_int(CritterSwarm.alive()).is_equal(0)


## 패를 고르면 부르는 순간 보이는 나비가 줄지 않는다 (12-28: 0장 여섯이 첫 장에서 셋이 됐다). 무는 벌레가 여섯이면 그림 나비는 없다.
func test_more_cards_never_show_fewer_bugs() -> void:
	var p := Player.new()
	p.hero = (load(SA) as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(auto_free(p))
	var c := SkillContext.new()
	c.player = p
	c.world = self
	c.hit_stop_enabled = false
	c.enemy_source = func() -> Array: return []
	var s := p.hero.kit.tap as CritterSkill
	for order: Array in [["wide", "wide", "wide", "many", "many", "many"], ["many", "many", "many", "wide", "wide", "wide"], ["many", "wide", "many", "wide", "many", "wide"]]:
		s.count = s.count_base
		s.max_alive = 20
		s.long_cards = 0
		s.bites = s.bites_base
		var before := 0
		for n in order.size() + 1:
			if n > 0 and order[n - 1] == "wide":
				s.count += 1
			elif n > 0:
				s.long_cards += 1
				s.bites += s.long_bites
			CritterSwarm.reset()
			s.cast(c, 0.0)
			var real := get_tree().get_nodes_in_group(CritterSkill.GROUP)
			var drawn := get_children().filter(func(x: Node) -> bool: return x is CritterSwarm)
			var shown: int = real.size() + drawn.reduce(func(k: int, w: CritterSwarm) -> int: return k + w.count, 0)
			assert_int(real.size()).is_equal(s.count + s.long_cards)  # 무는 벌레 수는 그대로
			assert_int(shown).override_failure_message("%s %d장" % [order, n]).is_greater_equal(maxi(before, s.count_base + s.swarm_extra))
			if real.size() >= s.count_base + s.swarm_extra:
				assert_array(drawn).is_empty()
			before = shown
			for x: Node in real + drawn:
				x.free()
		s.flutter_ratio = 1.0  # 번지는 나비: 무는 큰 벌레는 셋이어도 부르는 순간은 고르기 전만큼
		CritterSwarm.reset()
		s.cast(c, 0.0)
		assert_int(s.swarm_count(CritterForms.THREADS) + CritterForms.THREADS).is_equal(before)
		var fill := get_children().filter(func(x: Node) -> bool: return x is CritterSwarm)
		assert_int(fill.size()).is_equal(1)
		assert_int((fill[0] as CritterSwarm).count).is_equal(before - CritterForms.THREADS)
		for x: Node in get_tree().get_nodes_in_group(CritterSkill.GROUP) + fill:
			x.free()
		s.flutter_ratio = 0.0


func test_critter_trail_is_bounded() -> void:
	var c := SummonCritter.new()
	c.trail_points = 5
	c.trail_gap = 0.0
	add_child(auto_free(c))
	for i in 40:
		c.global_position = Vector2(i * 3.0, 0)
		c._trail_step(1.0 / 60.0)
	assert_int(c._trail.size()).is_equal(5)


func test_sundial_numbers_unchanged_and_twelve_glyphs() -> void:
	var s := (load(SJ) as HeroData).kit.counter as SundialSkill
	assert_int(s.damage).is_equal(30)
	assert_float(s.slow_factor).is_equal_approx(0.3, 0.001)
	assert_int(s.zodiac.length()).is_equal(s.vfx_impact.tick_count)  # 눈금마다 한 글자
	assert_object(s.mark_art).is_not_null()
	assert_float(s.edge_thick).is_greater(0.0)
	assert_float(s.edge_time).is_less_equal(1.0)
	assert_float(s.mark_color.r - maxf(s.mark_color.g, s.mark_color.b)).is_less(0.3)  # 금빛 (빨강 아님)


func test_sundial_fx_runs_and_ends() -> void:
	var s := (load(SJ) as HeroData).kit.counter as SundialSkill
	var n := SundialFx.new()
	n.skill = s
	n._life = maxf(s.mark_time, s.edge_time)
	add_child(n)
	for i in ceili(n._life * 60.0) + 2:
		if is_instance_valid(n):
			n._process(1.0 / 60.0)
	await await_idle_frame()
	assert_bool(is_instance_valid(n)).is_false()


## 실제 길: SundialFx.start가 SweepRun 눈금에 글자를 엮어, 눈금마다 한 글자 (0번은 생성자에서 이미 지남), 원래 눈금 콜백도 그대로.
func test_sundial_glyphs_follow_sweep_ticks() -> void:
	var s := (load(SJ) as HeroData).kit.counter as SundialSkill
	var player: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	var ctx := SkillContext.new()
	ctx.player = player
	ctx.fx = fx
	ctx.world = self
	var ticks := s.vfx_impact.tick_count
	var seen := [0]
	var run := SweepRun.new(func(_en: Enemy) -> bool: return false, Vector2.ZERO, [] as Array[Enemy], 0.0, 1.0, 0.42, ticks,
		func(_i: int) -> void: seen[0] += 1, Callable())
	var n := SundialFx.start(ctx, s, Vector2.ZERO, [] as Array[Enemy], run)
	assert_object(n).is_not_null()
	run.tick(1.0)
	assert_int(fx.record_count()).is_equal(ticks)  # 눈금마다 글자 하나
	assert_int(seen[0]).is_equal(ticks)  # 원래 눈금 콜백(번쩍임)도 모두 불림
	assert_bool(s.zodiac.unicode_at(0) >= 0xAC00 and s.zodiac.unicode_at(0) <= 0xD7A3).is_true()  # 한글 (붓 글꼴에 있는 글자)
	if is_instance_valid(n):
		n.free()


## 4타 안 가 (사용자 2026-12-06): 세종·사임당도 연타 끝마다, 피해 숫자 그대로, 겹침 상한.
func test_skill4_free_rules() -> void:
	var sj := load(SJ) as HeroData
	var sa := load(SA) as HeroData
	assert_bool(sj.kit.combo_finisher_free).is_true()
	assert_bool(sa.kit.combo_finisher_free).is_true()
	var jg := sj.kit.tap as JeongeumSkill
	assert_int(jg.damage).is_equal(12)  # 정음진 한 틱 10→12 (메인 12-18, 985dd7ba)
	assert_float(jg.launch_px).is_equal(0.0)
	assert_float(jg.glyph_hit_radius).is_greater(30.0)
	assert_int(jg.max_rings).is_between(1, 3)
	var cr := sa.kit.tap as CritterSkill
	assert_int(cr.damage).is_equal(5)
	assert_float(cr.bite_radius).is_greater(0.0)
	var g := SkillGrowthData.get_default()
	assert_bool(g.hit_props.has("bite_radius") and g.hit_props.has("glyph_hit_radius")).is_true()  # 단계 판정 크기 ×1.3을 받음


func test_area_bite_hits_neighbours() -> void:
	var ctx := SkillContext.new()
	var enemies: Array = []
	var mk := func(pos: Vector2) -> Enemy:
		var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
		e.data = load("res://data/enemies/chaser.tres")
		add_child(auto_free(e))
		e.set_physics_process(false)
		e.global_position = pos
		enemies.append(e)
		return e
	var t: Enemy = mk.call(Vector2.ZERO)
	var near: Enemy = mk.call(Vector2(30, 0))
	var far: Enemy = mk.call(Vector2(300, 0))
	ctx.enemy_source = func() -> Array: return enemies
	var c: SummonCritter = auto_free(SummonCritter.new())
	c.ctx = ctx
	c.damage = 4
	c.bite_radius = 50.0
	add_child(c)
	var hp := [near.health.current, far.health.current]
	assert_int(CritterBite.area(c, t)).is_equal(1)
	assert_int(near.health.current).is_less(hp[0])
	assert_int(far.health.current).is_equal(hp[1])


## 사용자 2026-12-06 "보스에 너무 강해서 (몰아 패고 경직)": 4타가 연타마다 나와도 우두머리급은 풀벌레 물기·정음진 글자에 멈칫하지 않는다.
func test_boss_tier_never_flinches_from_skill4() -> void:
	assert_bool(((load(SA) as HeroData).kit.tap as CritterSkill).boss_soft).is_true()
	assert_bool(((load(SJ) as HeroData).kit.tap as JeongeumSkill).boss_soft).is_true()
	var boss: Enemy = load("res://scenes/enemy.tscn").instantiate()
	boss.data = load("res://data/enemies/boss_general.tres")
	add_child(auto_free(boss))
	boss.set_physics_process(false)
	var c: SummonCritter = auto_free(SummonCritter.new())
	c.flinch = 2
	c.bites = 4
	c.hits = 3  # 마지막 큰 물기 차례
	c.boss_soft = true
	assert_bool(c.soft_bite(boss)).is_true()
	c.boss_soft = false
	assert_bool(c.soft_bite(boss)).is_false()  # 예전: 마지막 물기는 멈칫


## 범위 물기는 우두머리급을 빼고 (검토: 털기를 피해 우두머리를 같이 무는 길).
func test_area_bite_skips_boss_tier() -> void:
	var ctx := SkillContext.new()
	var enemies: Array = []
	var t: Enemy = load("res://scenes/enemy.tscn").instantiate()
	t.data = load("res://data/enemies/chaser.tres")
	add_child(auto_free(t))
	t.set_physics_process(false)
	var boss: Enemy = load("res://scenes/enemy.tscn").instantiate()
	boss.data = load("res://data/enemies/boss_general.tres")
	add_child(auto_free(boss))
	boss.set_physics_process(false)
	boss.global_position = Vector2(20, 0)
	enemies.append(t)
	enemies.append(boss)
	ctx.enemy_source = func() -> Array: return enemies
	var c: SummonCritter = auto_free(SummonCritter.new())
	c.ctx = ctx
	c.damage = 4
	c.bite_radius = 50.0
	add_child(c)
	var hp := boss.health.current
	assert_int(CritterBite.area(c, t)).is_equal(0)
	assert_int(boss.health.current).is_equal(hp)


## 사용자 2026-12-06 ①: 단계로 안 크던 판정이 단계를 받음 (무는 거리·지나간 자리 느림·끌기 반경), 우두머리는 멈칫 대신 느림.
func test_stage_scaled_reach_and_trail_slow() -> void:
	var g := SkillGrowthData.get_default()
	for p in ["touch_radius", "trail_slow_radius", "gather_radius", "bite_radius", "glyph_hit_radius"]:
		assert_bool(g.hit_props.has(p)).override_failure_message(p).is_true()
	var cr := (load(SA) as HeroData).kit.tap as CritterSkill
	assert_float(cr.trail_slow_radius).is_greater(0.0)
	assert_float(cr.boss_bite_slow).is_less(1.0)
	var ctx := SkillContext.new()
	var en: Enemy = load("res://scenes/enemy.tscn").instantiate()
	en.data = load("res://data/enemies/chaser.tres")
	add_child(auto_free(en))
	en.set_physics_process(false)
	ctx.enemy_source = func() -> Array: return [en]
	var c: SummonCritter = auto_free(SummonCritter.new())
	c.ctx = ctx
	c.trail_slow_radius = 40.0
	add_child(c)
	assert_int(CritterBite.trail_slow_at(c, Vector2(10, 0))).is_equal(1)
	assert_float(en.speed_scale()).is_less(1.0)


## 검토 12-06: 꼬리 느림은 날아갈 때만·우두머리급 빼기, 무는 거리 0단계도 예전(34)만큼 (45 × 0.75).
func test_trail_slow_only_when_flying_and_not_boss() -> void:
	var cr := (load(SA) as HeroData).kit.tap as CritterSkill
	assert_float(cr.touch_radius * 0.75).is_greater_equal(33.0)
	var ctx := SkillContext.new()
	var boss: Enemy = load("res://scenes/enemy.tscn").instantiate()
	boss.data = load("res://data/enemies/boss_general.tres")
	add_child(auto_free(boss))
	boss.set_physics_process(false)
	ctx.enemy_source = func() -> Array: return [boss]
	var c: SummonCritter = auto_free(SummonCritter.new())
	c.ctx = ctx
	c.trail_slow_radius = 60.0
	add_child(c)
	assert_int(CritterBite.trail_slow_at(c, Vector2.ZERO)).is_equal(0)  # 우두머리급은 꼬리 느림 없음
	var src := FileAccess.get_file_as_string("res://scripts/combat/summon_critter.gd")
	assert_bool(src.contains("trail_fly_min")).is_true()  # 머무는 동안은 끔
