extends CardsV4Rig
## 낙뢰 범위 (12-26, 24판으로): 벼락 하나 60 / 70 / 80 / 104 / 116, 적을 찾는 거리 460 + 적 몸. 화면 밖의 적은 고르지 않는다.


func test_each_card_widens_one_bolt() -> void:
	SkillGrowthData.mode = 1
	SkillGrowthData.top_open = true
	var g := SkillGrowthData.get_default()
	for k in 5:
		var s := g.scaled_def(_build(GW, {&"bolt_wide": k} if k > 0 else {}).hero.kit.charge as SkillDef) as LightningSkill
		assert_float(s.splash_radius).override_failure_message("넓게 %d장 %.1f" % [k, s.splash_radius]).is_equal_approx([60.0, 70.0, 80.0, 104.0, 116.0][k], 0.6)
		assert_float(s.last_radius_mult).is_equal(1.5)


## 전장과 같은 상한을 켜도 460까지 찾고 (바닥에 떨어지는 벼락은 340 안), 그 밖은 안 맞는다.
func test_finds_foes_up_to_460_with_the_cap_on() -> void:
	assert_bool(CardFree.range_capped()).is_true()
	var rb := _build(GW)
	var near := _foe(Vector2(450, 0), BOSS)
	var far := _foe(Vector2(-560, 0), BOSS)  # 몸 반지름(46)과 끝 여유(20)까지 넣어도 밖
	ctx.skill = SkillGrowthData.get_default().scaled_def(rb.hero.kit.charge)
	ctx.skill.cast(ctx, 1.0)
	for i in 150:
		await get_tree().physics_frame
	assert_int(int(near.get_meta(&"raw"))).is_greater(0)
	assert_int(int(far.get_meta(&"raw"))).is_equal(0)


## 끌어서 겨눠도 바닥에 떨어지는 벼락은 영웅에서 340 안이다 (고르는 거리만 480까지).
func test_ground_bolts_stay_within_340() -> void:
	for steered: bool in [false, true]:
		var rb := _build(GW, {&"bolt_wide": 3})
		ctx.skill = SkillGrowthData.get_default().scaled_def(rb.hero.kit.charge)
		ctx.aim_steered = steered
		ctx.aim_dir = Vector2.RIGHT
		var at := PackedVector2Array()
		var hear := func(e: StringName, pos: Vector2, _r: float) -> void:
			if e != SkillContext.STRIKE:
				at.append(pos)
		ElementEvents.listen(hear)
		ctx.skill.cast(ctx, 1.0)
		for i in 150:
			await get_tree().physics_frame
		ElementEvents.unlisten(hear)
		assert_int(at.size()).is_greater(3)
		for p in at:
			assert_float(p.length()).override_failure_message("끌기 %s: %s" % [steered, p]).is_less_equal(340.0)


## 화면이 있으면 화면 안의 적만 고른다.
func test_foes_off_the_screen_are_not_picked() -> void:
	var rb := _build(GW)
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	var half := CameraView.rect(get_viewport()).size * 0.5
	if half.x >= 440.0 and half.y >= 440.0:
		cam.zoom = Vector2.ONE * (half.x / 300.0)
	var foe := _foe(Vector2(440, 0) if CameraView.rect(get_viewport()).size.x * 0.5 < 400.0 else Vector2(0, 440), BOSS)
	assert_bool(StrongestFoe.seen(foe)).is_false()
	var at := []
	var hear := func(_e: StringName, pos: Vector2, _r: float) -> void: at.append(pos)
	ElementEvents.listen(hear)
	ctx.skill = SkillGrowthData.get_default().scaled_def(rb.hero.kit.charge)
	ctx.skill.cast(ctx, 1.0)
	for i in 150:
		await get_tree().physics_frame
	ElementEvents.unlisten(hear)
	assert_int(int(foe.get_meta(&"raw"))).is_equal(0)
	assert_array(at).override_failure_message("화면 밖의 적 자리에 벼락").not_contains([foe.global_position])


## 바로 앞의 대장은 벼락 크기와 상관없이 다 맞는다: 채우는 몫 때문에 넓게 패가 손해가 되지 않게 0~4장이 줄지 않는다.
func test_wide_cards_never_cost_a_near_boss() -> void:
	SkillGrowthData.mode = 1
	SkillGrowthData.top_open = true
	var out := []
	for k in 5:
		enemies.clear()
		seed(7)
		VfxRng.seed_for_test(7)
		var rb := _build(GW, {&"bolt_wide": k} if k > 0 else {})
		var boss := _foe(Vector2(150, 0), BOSS)
		ctx.skill = SkillGrowthData.get_default().scaled_def(rb.hero.kit.charge)
		ctx.skill.cast(ctx, 1.0)
		for i in 150:
			await get_tree().physics_frame
		out.append(int(boss.get_meta(&"raw")))
	VfxRng.reset()
	print("[form-dmg] 낙뢰 넓게 0~4장, 앞의 대장 하나 %s" % [out])
	assert_int(out[0]).is_greater(0)
	for k in range(1, 5):
		assert_int(out[k]).override_failure_message("넓게 %d장 %s" % [k, out]).is_greater_equal(out[k - 1])


const AIM := [214.0, 240.0, 273.0, 306.0, 339.0]


## 끌어 겨눈 원 (33, 29의 크기로): 넓게 장마다 214 / 240 / 273 / 306 / 339. 그린 원 = 고르는 원 (전장의 범위 끝을 켠 채로, 변형도).
func test_the_aim_circle_is_what_gets_picked() -> void:
	SkillGrowthData.mode = 1
	SkillGrowthData.top_open = true
	var g := SkillGrowthData.get_default()
	assert_bool(CardFree.range_capped()).is_true()
	for form: bool in [false, true]:
		for k in 5:
			enemies.clear()
			var s := (g.scaled_def(_build(GW, {&"bolt_wide": k} if k > 0 else {}).hero.kit.charge as SkillDef) as LightningSkill).duplicate() as LightningSkill
			var why := "변형 %s, 넓게 %d장" % [form, k]
			assert_float(FoeMark.circle(s) + s.aim_edge_px).override_failure_message(why).is_equal_approx(AIM[k], 0.01)
			if form:
				s.pillar_grow = 2.0
			ctx.skill = s
			ctx.aim_dir = Vector2.RIGHT
			ctx.aim_steered = true
			var mid := Vector2(s.steer_reach, 0)
			var inside := _foe(mid + Vector2(AIM[k] - 6.0, 0), SOLDIER)  # 영웅에서 가장 먼 쪽 끝
			var outside := _foe(mid + Vector2(0, AIM[k] + 40.0), SOLDIER)
			s.cast(ctx, 1.0)
			for i in 150:
				await get_tree().physics_frame
			assert_int(int(inside.get_meta(&"raw"))).override_failure_message(why + " 안").is_greater(0)
			assert_int(int(outside.get_meta(&"raw"))).override_failure_message(why + " 밖").is_equal(0)
			inside.remove_from_group(Enemy.GROUP)
			outside.remove_from_group(Enemy.GROUP)


## 많은 벼락 (39): 석 장까지는 지직임도 한 번씩, 넉 장째는 벼락만 는다. 한 타 피해는 0장부터 넉 장까지 그대로다.
func test_the_fourth_card_adds_bolts_only() -> void:
	SkillGrowthData.mode = 1
	for k in 5:
		var s := _build(GW, {&"bolt_more": k} if k > 0 else {}).hero.kit.charge as LightningSkill
		assert_int(s.max_bolts).is_equal(GW.kit.charge.max_bolts + 3 * k)
		assert_int(s.crackle_hits).is_equal(GW.kit.charge.crackle_hits + mini(k, 3))
		assert_float(float(s.damage) / s.crackle_hits).is_equal_approx(float(GW.kit.charge.damage) / GW.kit.charge.crackle_hits, 0.35)
