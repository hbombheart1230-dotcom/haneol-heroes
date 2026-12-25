extends CardsV4Rig
## 정복자의 일격은 한 번 내리찍는다 (12-25 "두 번 쓴 것처럼 보인다"): 완성도 옥새 하나·땅 하나, 깨진 땅이 바깥으로 이어 솟는다.

const DT := 1.0 / 60.0
const MODES := {"0장": {}, "많이3": {&"conq_power": 3}, "완성": {&"conq_power": 3, &"conq_wide": 3}}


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


## 이어 솟음: 가까운 적부터 저마다 한 번, 더해지는 피해는 예전 되찍기와 같고, 다시 띄우거나 기절시키지 않는다. 우두머리 무력화 몫은 남는다.
func test_heave_spreads_outward_once() -> void:
	SkillGrowthData.mode = 0
	var rb := _build(GW, MODES["완성"])
	var c := rb.hero.kit.counter as ConquerorSkill
	var near := _foe(Vector2(70, 0))
	var far := _foe(Vector2(-c.radius * 0.9, 0))
	var b := _foe(Vector2(0, 100), UnframedBoss.of(MID))
	b.phase_invuln = 0.0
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
	for e: Enemy in [near, far]:
		assert_int(int(e.get_meta(&"raw"))).is_equal(roundi(c.damage * c.restamp_ratio))
	assert_float(BossBreak.ratio(b)).is_less(1.0)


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
	for i in 60:
		run.tick(DT)
	assert_int(int(far.get_meta(&"n"))).is_equal(0)
