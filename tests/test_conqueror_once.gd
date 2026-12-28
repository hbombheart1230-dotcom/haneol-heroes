extends CardsV4Rig
## 정복자의 일격은 한 번 내리찍는다 (12-25 "두 번 쓴 것처럼 보인다"): 완성도 옥새 하나·땅 하나, 깨진 땅이 바깥으로 이어 솟는다.

const DT := 1.0 / 60.0
const MODES := {"0장": {}, "많이3": {&"conq_power": 3}, "완성": {&"conq_power": 3, &"conq_wide": 3, &"major_restamp": 1}}  # 완성 패를 직접: 12-27부터 줄이 다 차도 저절로 안 붙는다


## 옥새(마지막 쾅)를 세는 정복자.
class Counting extends ConquerorSkill:
	var stamps := 0

	func _burst(ctx: SkillContext, center: Vector2) -> void:
		stamps += 1
		super(ctx, center)


func _counting(from: ConquerorSkill) -> Counting:
	var c := Counting.new()
	for p in from.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.usage & PROPERTY_USAGE_STORAGE:
			c.set(p.name, from.get(p.name))
	return c


func _layer() -> void:
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)


func test_one_stamp_and_one_ground_for_each_strike() -> void:
	SkillGrowthData.mode = 0
	for name: String in MODES:
		enemies.clear()
		var rb := _build(GW, MODES[name])
		_foe(Vector2(90, 0))
		_layer()
		var c := _counting(rb.hero.kit.counter as ConquerorSkill)
		assert_bool(c.restamp_delay > 0.0).override_failure_message(name).is_equal(name == "완성")
		ctx.skill = c
		var grounds := [0]
		var on_add := func(n: Node) -> void: grounds[0] += 1 if n is GwQuakeGround else 0
		get_tree().node_added.connect(on_add)
		var run := c.cast(ctx, 1.0)
		var far := -1.0
		for i in 130:
			await get_tree().physics_frame
			if not run.finished:
				run.tick(DT)
			for g: GwQuakeGround in ctx.fx.find_children("*", "GwQuakeGround", true, false):
				far = maxf(far, g.wave())
		get_tree().node_added.disconnect(on_add)
		print("[conq-once] %s 옥새 %d 땅 %d 솟은 앞 %.2f" % [name, c.stamps, grounds[0], far])
		assert_int(c.stamps).override_failure_message("%s 옥새 %d" % [name, c.stamps]).is_equal(1)
		assert_int(grounds[0]).override_failure_message("%s 땅 %d" % [name, grounds[0]]).is_equal(1)
		if name == "완성":
			assert_float(far).is_greater(0.9)
		else:
			assert_float(far).is_less(0.0)


## 이어 솟음: 가까운 적부터 저마다 한 번, 더해지는 피해는 예전 되찍기와 같고, 다시 띄우거나 기절시키지 않는다.
func test_heave_spreads_outward_once() -> void:
	SkillGrowthData.mode = 0
	var rb := _build(GW, MODES["완성"])
	var c := rb.hero.kit.counter as ConquerorSkill
	var near := _foe(Vector2(70, 0))
	var far := _foe(Vector2(-c.radius * 0.9, 0))
	_layer()
	ctx.skill = c
	var run := ConquerorSkill.HeaveRun.new(c, ctx, Vector2.ZERO, 0)
	var at := {}
	var t := 0.0
	while not run.finished and t < 4.0:
		t += DT
		run.tick(DT)
		for e: Enemy in enemies:
			if int(e.get_meta(&"n")) > 0 and not at.has(e):
				at[e] = t
	assert_float(t).is_equal_approx(c.beat_interval * (c.beats - 1) + c.restamp_delay + c.heave_time, 0.05)
	assert_float(at[near]).is_less(at[far] - 0.1)
	for e: Enemy in enemies:
		assert_int(int(e.get_meta(&"n"))).is_equal(1)
		assert_bool(e.is_stunned()).is_false()
		assert_bool(e.launch.active()).is_false()
		assert_int(int(e.get_meta(&"raw"))).is_equal(roundi(c.damage * c.restamp_ratio))


## 번지는 땅 (32): 맞는 넓이는 완성 그대로, 졸병에게 더 세고 대장에게 약하다. 안에서 밖으로 차례로 맞고 졸병만 바깥으로 밀린다. 쾅에는 졸병이 땅에 남는다.
func test_wave_pushes_soldiers_outward_inside_the_same_reach() -> void:
	SkillGrowthData.mode = 0
	var rb := _build(GW, {&"conq_power": 3, &"conq_wide": 3, &"conq_spread": 1})
	var c := rb.hero.kit.counter as ConquerorSkill
	assert_float(c.wave_push).is_greater(0.0)
	var near := _foe(Vector2(60, 0), SOLDIER)
	var far := _foe(Vector2(0, c.radius * 0.85), SOLDIER)
	var out := _foe(Vector2(-c.radius * 1.3, 0), SOLDIER)
	var boss := _foe(Vector2(-80, 0), BOSS)
	_layer()
	ctx.skill = c
	var run := ConquerorSkill.HeaveRun.new(c, ctx, Vector2.ZERO, 0)
	var at := {}
	for i in 120:
		run.tick(DT)
		for e: Enemy in enemies:
			if int(e.get_meta(&"n")) > 0 and not at.has(e):
				at[e] = i
	assert_array([near, far, out, boss].map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))).is_equal([1, 1, 0, 1])
	assert_int(int(far.get_meta(&"raw"))).is_equal(roundi(c.damage * c.wave_crowd))
	assert_int(int(boss.get_meta(&"raw"))).is_equal(roundi(c.damage * c.wave_boss))
	assert_int(at[near]).is_less(at[far])
	assert_bool(far.launch.active()).is_true()
	assert_float(far.launch.dir().y).is_greater(0.9)  # 바깥으로
	assert_bool(boss.launch.active()).is_false()


## 구역을 넘으면 솟다가 그만둔다.
func test_cancel_stops_the_heave() -> void:
	SkillGrowthData.mode = 0
	var rb := _build(GW, MODES["완성"])
	var c := rb.hero.kit.counter as ConquerorSkill
	var far := _foe(Vector2(c.radius * 0.9, 0))
	_layer()
	ctx.skill = c
	var run := ConquerorSkill.HeaveRun.new(c, ctx, Vector2.ZERO, 0)
	GwQuakeGround.stamp(ctx.fx, Vector2.ZERO, c.radius + c.ring_edge_px, 1.0, 2)
	while run.left > -c.heave_time * 0.3:
		run.tick(DT)
	assert_object(run.ground).is_not_null()
	assert_bool(run.cancel()).is_true()
	assert_float(run.ground.wave()).is_less(0.0)
	assert_float(run.ground._stay).is_greater(0.0)  # 금은 한 번에 사라지지 않고 버티던 만큼 버티다 걷힌다
	for i in 60:
		run.tick(DT)
	assert_int(int(far.get_meta(&"n"))).is_equal(0)


## 우두머리는 기절 대신 무력화가 깎인다 (피해 몫 말고도). 솟음에 죽은 우두머리는 무력화되지 않는다.
func test_heave_chips_a_living_boss_only() -> void:
	SkillGrowthData.mode = 0
	var rb := _build(GW, MODES["완성"])
	var left := []
	for row: Array in [[0.0, 9999999], [1.2, 9999999], [1.2, 1]]:
		enemies.clear()
		var b := _foe(Vector2(80, 0), UnframedBoss.of(MID))
		b.phase_invuln = 0.0
		b.health.current = row[1]
		var c := rb.hero.kit.counter.duplicate() as ConquerorSkill
		c.stun_time = row[0]
		ctx.skill = c
		if row[1] == 1:
			b.poise.gauge = b.poise.gauge_max - 0.001
			c.damage = 2
		var run := ConquerorSkill.HeaveRun.new(c, ctx, Vector2.ZERO, 0)
		for i in 90:
			run.tick(DT)
		if row[1] == 1:
			assert_bool(b.health.is_dead()).is_true()
			assert_bool(BossBreak.broken(b)).is_false()
		else:
			assert_bool(b.is_stunned()).is_false()
			left.append(BossBreak.ratio(b))
	assert_float(left[1]).override_failure_message("남은 게이지 %s" % [left]).is_less(left[0])


## 땅이 남아 있는 자리에 새로 내리찍으면 앞의 솟음은 끝나고 처음부터.
func test_new_strike_on_the_same_ground_ends_the_old_heave() -> void:
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	var g := GwQuakeGround.stamp(fx, Vector2.ZERO, 270.0, 1.0, 2)
	g._process(0.2)
	g.heave(0.5)
	g._process(0.2)
	assert_float(g.wave()).is_between(0.3, 0.5)
	assert_object(GwQuakeGround.stamp(fx, Vector2.ZERO, 270.0, 0.0, 2)).is_same(g)
	g._process(0.3)
	assert_float(g.wave()).is_less(0.0)
	assert_float(g._stay).is_equal(0.0)


## 쾅의 그림 (33): 완성과 두 변형은 맞은 적 위의 회색 호와 영웅 앞 먼지를 비운다. 옥새가 가운데로 와서 0장도 (12-28).
func test_the_last_strike_leaves_the_ground_to_show() -> void:
	SkillGrowthData.mode = 0
	for row: Array in [[MODES["0장"], true], [MODES["완성"], true], [MODES["완성"].merged({&"conq_spread": 1}), true], [MODES["완성"].merged({&"conq_seal": 1}), true]]:
		var c := _build(GW, row[0]).hero.kit.counter as ConquerorSkill
		assert_bool(c.ground_shows()).override_failure_message(str(row[0])).is_equal(row[1])
		var left := []
		for x: float in [60.0, 160.0]:
			var e := _foe(Vector2(x, 0), SOLDIER)
			AirJuggle.launch(e, c.air_launch_px)
			c._less_dust(e, Vector2.ZERO)
			for n in e.get_parent().get_children():
				if n is AirSlamFx:
					for m: Array in n._marks:
						if float(m[1]) <= 0.0:
							left.append(m[4] if m.size() > 4 else 1.0)
					n.free()
		assert_array(left).override_failure_message(str(row[0])).is_equal([0.0, QuakeSkill.DUST_FAR] if row[1] else [1.0, 1.0])


## 어두운 바닥에서는 갈라진 금의 턱이 비친다 (검은 금이 묻혔다, 37). 밝은 바닥은 예전 그대로.
func test_the_cracks_show_on_a_dark_floor() -> void:
	var was := TelegraphStyleData.floor_luma
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	var first: GwQuakeGround = null
	for row: Array in [[1.0, 0.0], [0.2, 1.0], [1.0, 0.0]]:  # 남은 땅이 다시 울릴 때도 지금 바닥을 따른다
		TelegraphStyleData.floor_luma = row[0]
		var g := GwQuakeGround.stamp(fx, Vector2.ZERO, 270.0, 1.0, 2)
		first = g if first == null else first
		assert_object(g).is_same(first)
		assert_float((g.material as ShaderMaterial).get_shader_parameter("night")).is_equal(row[1])
	TelegraphStyleData.floor_luma = was
