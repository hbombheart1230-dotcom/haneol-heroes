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
