extends CardsV4Rig
## 뇌진격은 한 바퀴에 한 번 (12-25 사용자 "뇌진격이 두번씩 나와"): 패를 어떻게 모아도 시전 하나에 내리찍는 그림·북소리·흔들림은 하나.
## 진짜 연타(자동 평타, 손 탭)로 돌려 시전 수와 지진 그림 수를 센다.

const DT := 1.0 / 60.0
const STATES := {"0장": {}, "많이1": {&"quake_heavy": 1}, "많이3": {&"quake_heavy": 3}, "넓게3": {&"quake_wide": 3},
	"완성": {&"quake_heavy": 3, &"quake_wide": 3, &"major_aftershock": 1}}


var _free := false


## 앞 묶음이 남긴 난이도·끝 단계·곁 모드·그림 난수를 읽지 않게 제 것을 놓고 시작한다 (돌 수가 24 = 24로 실패했다, 12-25).
func before_test() -> void:
	super.before_test()
	_free = CardFree.on
	CardFree.on = false
	SkillGrowthData.mode = 0
	SkillGrowthData.top_open = false
	VfxRng.seed_for_test(7)


func after_test() -> void:
	super.after_test()
	CardFree.on = _free
	VfxRng.reset()


## secs초 동안 연타. 반환: {casts: 시전 시각들, draws: 지진 그림 수, swings: 평타 수}.
func _loop(cards: Dictionary, hand: bool, secs: float) -> Dictionary:
	enemies.clear()
	var rb := _build(GW, cards)
	var atk := AutoAttack.new()
	atk.name = "AutoAttack"
	atk.player = player
	atk.data = GW.attack.duplicate()
	atk.projectile_parent = self
	player.add_child(atk)
	atk.set_physics_process(false)
	_foe(Vector2(60, 0))
	var c: SkillCaster = auto_free(SkillCaster.new())
	c.player = player
	c.kit = rb.hero.kit
	c.world = self
	c.enemy_source = func() -> Array: return enemies
	c.hit_stop_enabled = false
	add_child(c)
	c.set_physics_process(false)
	var now := [0.0]
	var out := {"casts": [], "draws": 0, "swings": 0}
	c.skill_started.connect(func(s: SkillCaster.Slot, _d: SkillDef) -> void:
		if s == SkillCaster.Slot.TAP:
			out.casts.append(now[0]))
	c.auto_attack().melee_swung.connect(func(_d: Vector2, _n: int) -> void: out.swings += 1)
	var on_add := func(n: Node) -> void:
		if n is QuakeEarthFx:
			out.draws += 1
	get_tree().node_added.connect(on_add)
	for i in ceili(secs / DT):
		now[0] += DT
		if hand and i % 14 == 0:
			c.combo_tap()
		atk.tick(DT, enemies)
		c.tick(DT, now[0])
		if i % 4 == 0:
			await get_tree().physics_frame
	get_tree().node_added.disconnect(on_add)
	return out


func test_one_drawing_for_each_cast_in_real_combos() -> void:
	for name: String in STATES:
		for hand in [false, true]:
			var r := await _loop(STATES[name], hand, 9.0)
			var gap := INF
			for i in range(1, r.casts.size()):
				gap = minf(gap, r.casts[i] - r.casts[i - 1])
			print("[quake-once] %s %s 시전 %d 그림 %d 평타 %d 가장 짧은 시전 사이 %.2f초" % [name, "손" if hand else "자동", r.casts.size(), r.draws, r.swings, gap])
			assert_int(r.casts.size()).is_greater(1)
			assert_int(r.draws).override_failure_message("%s 시전 %d 그림 %d" % [name, r.casts.size(), r.draws]).is_between(r.casts.size() - 1, r.casts.size())
			assert_float(gap).override_failure_message("%s 시전 사이 %.2f" % [name, gap]).is_greater(0.8)


## 꺼 둔 짝 '땅울림 마무리'가 다시 켜지면 뇌진격이 또 울린다: 꺼진 채인지.
func test_rumble_pair_is_off() -> void:
	assert_bool(GW.upgrade_pool.synergies.any(func(s: SynergyDef) -> bool: return s.effect is SynergyAftershock)).is_false()


## 완성: 땅이 가운데서 바깥으로 이어 솟는다. 가까운 적이 먼저, 먼 적이 나중에, 저마다 한 번. 더해지는 피해는 예전 여진과 같고 (혼절 표시가 쌓이던 몫은 빼고), 다시 띄우거나 끌거나 기절시키지 않는다.
func test_completion_is_one_quake_that_spreads() -> void:
	var rb := _build(GW, STATES["완성"])
	var q := rb.hero.kit.tap as QuakeSkill
	var near := _foe(Vector2(70, 0))
	var far := _foe(Vector2(-q.radius * 0.9, 0))
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	ctx.skill = q
	var run := QuakeSkill.AftershockRun.new(q, ctx, Vector2.ZERO)
	var at := {}
	var t := 0.0
	while not run.finished and t < 3.0:
		t += DT
		run.tick(DT)
		for e: Enemy in enemies:
			if int(e.get_meta(&"n")) > 0 and not at.has(e):
				at[e] = t
	assert_float(t).is_equal_approx(q.aftershock_delay + q.heave_time, 0.05)
	assert_float(at[near]).is_less(at[far] - 0.1)
	for e: Enemy in enemies:
		assert_int(int(e.get_meta(&"n"))).is_equal(1)
		assert_int(int(e.get_meta(&"raw"))).is_between(roundi(q.damage * q.aftershock_ratio * q.fill_of(e)) - 1, roundi(q.damage * q.aftershock_ratio * q.fill_of(e)) + 1)  # 졸병 몫(crowd_fill)까지, 반올림 한 끗
		assert_bool(e.is_stunned()).is_false()
		assert_bool(e.launch.active()).is_false()


## 흙먼지는 몸 아래 층에서 여섯까지만, 땅은 칠 때마다 벌컥 벌어졌다 앉는다 (12-26 메인: 돌이 적과 체력 줄을 덮지 않게).
func test_dust_stays_low_short_and_few() -> void:
	var g: GroundDust = auto_free(GroundDust.new())
	for i in 20:
		g.pop(Vector2(80, 0), Vector2.RIGHT, 30.0)
	assert_int(g.made).is_equal(GroundDust.MOST)
	g._process(GroundDust.TIME + 0.01)
	assert_int(g.live()).is_equal(0)
	var q: QuakeEarthFx = auto_free(QuakeEarthFx.new())
	assert_float(q.jolt()).is_equal(0.0)
	q.kick()
	assert_float(q.jolt()).is_equal(1.0)
	q._t = QuakeEarthFx.KICK
	assert_float(q.jolt()).is_equal(0.0)
	var fx: QuakeEarthFx = auto_free(QuakeEarthFx.new())
	assert_bool(SkillArtLayer.lowers(fx)).is_true()


## 많이는 한 지진 안에서 읽힌다: 는 타마다 같은 금이 벌컥 벌어지며 흙먼지가 쓸린다. 0장에는 없다 (사용자가 좋아한 그림 그대로).
## 완성은 여섯이 바깥으로 차례로, 많이보다 큰 조각이다.
func test_stones_tell_the_cards_apart() -> void:
	for mode in [0, 1, 2]:
		SkillGrowthData.mode = mode
		var full := SkillRows.full()
		for seed in 4:
			var most := {}
			most["0장"] = await _stones({}, seed)
			most["넓게"] = await _stones({&"quake_wide": full}, seed)
			most["많이1"] = await _stones({&"quake_heavy": 1}, seed)
			most["많이"] = await _stones({&"quake_heavy": full}, seed)
			most["완성"] = await _stones({&"quake_heavy": full, &"quake_wide": full, &"major_aftershock": 1}, seed)
			print("[quake-once] 난이도 %d 난수 %d 돌 %s" % [mode, seed, most])
			assert_int(most["0장"]).is_equal(0)
			assert_int(most["넓게"]).is_equal(0)
			assert_int(most["많이"]).is_greater(most["많이1"])
			assert_int(most["완성"]).is_greater_equal(most["많이"])
			assert_int(most["완성"]).is_less_equal(GroundDust.MOST)


## 많은 진동 (37): 금은 그대로 두고 타마다 길고 굵게 자란다. 곁가지는 제 타에야 나오고, 끝 타가 가장 크게 튀고, 닿는 끝을 넘지 않는다.
func test_the_same_cracks_grow_to_the_last_beat() -> void:
	var d := load("res://data/vfx/skill/gw_earth/quake_earth.tres") as EarthCrackData
	for beats in [3, 4, 5, 6]:
		var fx: QuakeEarthFx = auto_free(QuakeEarthFx.new())
		fx.data = d
		fx.reach = 200.0
		fx._paths = QuakeEarthFx.plan(d, 2, 200.0, 5)
		var was := fx._paths.duplicate(true)
		fx.many(beats)
		assert_array(fx._paths.slice(0, was.size())).is_equal(was)  # 새로 찍지 않는다
		var far := 0.0
		var seen := {}
		for p: Dictionary in fx._paths.slice(was.size()):
			seen[p["beat"]] = true
			assert_float(fx._many.sprout(p["beat"], 0.0)).is_equal(0.0)
			for v: Vector2 in p["pts"]:
				far = maxf(far, v.length())
		assert_int(seen.size()).is_equal(beats - 1)
		assert_float(far).is_less_equal(200.0)
		var long := fx._many.length(0.0)
		var fat := fx._many.fat(0.0)
		var jolt := 0.0
		for b in range(1, beats):
			fx._t = 0.12 * b
			fx.strike(b)
			assert_float(fx.jolt()).is_greater(jolt)
			jolt = fx.jolt()
			fx._t += QuakeMany.GROW
			assert_float(fx._many.length(fx._t)).is_greater(long)
			assert_float(fx._many.fat(fx._t)).is_greater(fat)
			long = fx._many.length(fx._t)
			fat = fx._many.fat(fx._t)
		assert_float(long).is_equal_approx(1.0, 0.001)  # 넓이는 0장 그대로
		assert_float(jolt).is_equal_approx(QuakeMany.LAST, 0.001)


## 이 패로 한 번 낸 뇌진격에서 쓸린 흙먼지 수.
func _stones(cards: Dictionary, seed: int) -> int:
	for q in get_children().filter(func(c: Node) -> bool: return c is QuakeEarthFx):
		q.free()  # 앞 시험의 땅 그림이 섞이지 않게
	enemies.clear()
	var rb := _build(GW, cards)
	_foe(Vector2(90, 0))
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	var d := rb.hero.kit.tap
	ctx.skill = d
	VfxRng.seed_for_test(seed)
	var run := d.cast(ctx, 1.0)
	var most := 0
	for i in 100:
		await get_tree().physics_frame
		if run and not run.finished:
			run.tick(DT)
		for q in get_children().filter(func(c: Node) -> bool: return c is QuakeEarthFx and not c.is_queued_for_deletion()):
			most = maxi(most, (q as QuakeEarthFx).dust.made)
	for q in get_children().filter(func(c: Node) -> bool: return c is QuakeEarthFx):
		q.free()  # 다음 셈에 섞이지 않게
	return most


## 우두머리는 기절 대신 무력화가 깎인다: 솟음도 예전 여진만큼 기절 몫을 깎는다 (몸은 안 묶인다).
func test_heave_still_chips_the_boss_gauge() -> void:
	var rb := _build(GW, STATES["완성"])
	var left := []
	for stun: float in [0.0, 0.5]:
		enemies.clear()
		var b := _foe(Vector2(80, 0), UnframedBoss.of(MID))
		b.phase_invuln = 0.0
		assert_bool(BossBreak.immune(b)).is_true()
		var q := rb.hero.kit.tap.duplicate() as QuakeSkill
		q.stun_time = stun
		ctx.skill = q
		var run := QuakeSkill.AftershockRun.new(q, ctx, Vector2.ZERO)
		for i in 60:
			run.tick(DT)
		assert_int(int(b.get_meta(&"n"))).is_equal(1)
		assert_bool(b.is_stunned()).is_false()
		left.append(BossBreak.ratio(b))
	assert_float(left[1]).override_failure_message("남은 게이지 %s" % [left]).is_less(left[0])


## 많은 진동의 금 (37): 어두운 바닥에서만 한쪽 가장자리가 비치고, 끝 타에 가장 밝다. 밝은 바닥은 그대로.
func test_many_cracks_show_on_a_dark_floor() -> void:
	var was := TelegraphStyleData.floor_luma
	var many := QuakeMany.new(5)
	var m := ShaderMaterial.new()
	m.shader = StrokeReveal.SHADER
	TelegraphStyleData.floor_luma = 1.0
	many.light(m, 0.0, 1.0)
	assert_that(m.get_shader_parameter("lip_px")).is_null()
	TelegraphStyleData.floor_luma = 0.3
	many.light(m, 0.0, many.hit(1, 0.1))
	var first := (m.get_shader_parameter("lip_col") as Color).get_luminance()
	var thin := float(m.get_shader_parameter("lip_px"))
	many.light(m, 0.6, many.hit(4, 0.5))
	assert_float((m.get_shader_parameter("lip_col") as Color).get_luminance()).is_greater(first)
	assert_float(float(m.get_shader_parameter("lip_px"))).is_greater(thin)
	TelegraphStyleData.floor_luma = was
