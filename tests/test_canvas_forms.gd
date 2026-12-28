extends FormGroundRig
## 사임당 화폭 변형 (32). 변형을 안 고른 완성과 견줘 풀리는 화폭은 떼에서, 조이는 화폭은 대장에서 1.2~1.3배, 반대쪽은 0.7~0.85배 (메인 12-26). [form-ground] 줄에 수를 남긴다.

const SWEEP := &"canvas_unroll"
const FOCUS := &"canvas_clamp"


func test_each_side_wins_its_own_ground() -> void:
	await _compare(&"charge", SWEEP, FOCUS)


## 풀리는 먹은 끝까지만, 한 적은 한 번만.
func test_unroll_hits_each_foe_once_inside_the_picture() -> void:
	var rb := _full(&"charge", SWEEP)
	var s := rb.hero.kit.charge as CanvasSkill
	_foe(Vector2(120, 0), SOLDIER)
	_foe(Vector2(0, -300), SOLDIER)
	_foe(Vector2(-390, 0), SOLDIER)
	ctx.skill = s
	CanvasForms._unroll(s, ctx, Vector2.ZERO, 340.0, 0)
	for i in 40:
		await get_tree().physics_frame
	assert_array(enemies.map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))).is_equal([1, 1, 0])


## 조이기 0.1초 전에 못박은 자리를 떠난 대장은 안 맞고, 서 있으면 세 번 맞는다.
func test_a_foe_that_leaves_the_locked_spot_is_missed() -> void:
	for leaves in [false, true]:
		enemies.clear()
		var rb := _full(&"charge", FOCUS)
		var s := rb.hero.kit.charge as CanvasSkill
		var boss := _foe(Vector2(110, 0), UnframedBoss.of(BOSS))
		ctx.skill = s
		CanvasForms._clamp(s, ctx, Vector2.ZERO, 340.0, 0)
		var t := 0.0
		for i in 60:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if leaves and t > CanvasForms.BEATS[-1] - 0.06:
				boss.global_position = Vector2(-300, 0)
		assert_int(int(boss.get_meta(&"n"))).is_equal(2 if leaves else 3)
		player.free()


## 기술을 내고 멀리 내달려도 낸 자리에서 재니 빈손이 아니고, 쓰러지면 남은 타가 안 나간다.
func test_running_off_keeps_the_strike_and_dying_ends_it() -> void:
	var got := []
	for how: String in ["서서", "내달려", "쓰러져"]:
		enemies.clear()
		var plain := _full(&"charge", &"")
		var boss := _foe(Vector2(110, 0), UnframedBoss.of(BOSS))
		var base := await _run_off(plain, how)
		_sweep(boss)
		enemies.clear()
		var rb := _full(&"charge", FOCUS)
		_foe(Vector2(110, 0), UnframedBoss.of(BOSS))
		got.append([base, await _run_off(rb, how)])
		_sweep(enemies[0])
	assert_int(got[0][1]).is_greater(got[0][0])
	assert_int(got[1][1]).is_equal(got[0][1])
	assert_int(got[2][1]).is_less(got[0][1])


## 판을 치운다: 남은 표식·늦은 타가 다음 판에 섞이지 않게.
func _sweep(boss: Enemy) -> void:
	for c in get_children():
		if c is DamageZone or c is TickDelay:
			c.free()
	boss.free()
	player.free()


func _run_off(rb: RunBuild, how: String) -> int:
	VfxRng.seed_for_test(3)
	FightRng.seed_run(3)
	var d := rb.hero.kit.charge as SkillDef
	ctx.skill = d
	var run := d.cast(ctx, 1.0)
	for i in 156:
		await get_tree().physics_frame
		if i == 6 and how == "내달려":
			player.global_position = Vector2(-420, 0)
		if i == 6 and how == "쓰러져":
			player.health.current = 0
		if run and not run.finished:
			run.tick(1.0 / 60.0)
	VfxRng.reset()
	return int((enemies[0] as Enemy).get_meta(&"raw"))


## 놓는 기술: 끝은 화폭이 놓인 가운데에서 잰다 (메인 12-26). 끌어 조준해 옆에 펼쳐도 둘레 어디나 464까지 맞는다.
func test_a_steered_scroll_reaches_its_end_from_where_it_lies() -> void:
	var rb := _full(&"charge", SWEEP)
	var s := rb.hero.kit.charge as CanvasSkill
	assert_float(s.reach_end()).is_equal(464.0)
	var center := Vector2(200, 0)
	_foe(center + Vector2(445, 0), SOLDIER)
	_foe(center + Vector2(540, 0), SOLDIER)
	_foe(center + Vector2(-445, 0), SOLDIER)
	ctx.skill = s
	CanvasForms._unroll(s, ctx, center, s.reach_end(), 0)
	for i in 40:
		await get_tree().physics_frame
	assert_array(enemies.map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))).is_equal([1, 0, 1])


## 화폭 변형: 고르는 것은 보이는 적만, 그림이 닿은 적은 화면 밖이라도 맞는다 (사용자 12-27).
func test_forms_hit_what_the_drawing_touches_off_the_screen() -> void:
	var rb := _build(SA)
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	cam.global_position = Vector2(get_viewport().get_visible_rect().size.x * 0.5 - 100.0, 0)  # 왼쪽 끝이 -100
	cam.force_update_scroll()
	var s := rb.hero.kit.charge as CanvasSkill
	s.range_end = 0.0  # 변형의 거름만 본다 (먼 데 닿는 기술의 공통 규칙은 test_range_end)
	ctx.skill = s
	var away := _foe(Vector2(-260, 0), SOLDIER)
	assert_bool(StrongestFoe.seen(away)).is_false()
	assert_object(FoeSpot.pick(ctx, Vector2.ZERO, 300.0, 40.0, Vector2.ZERO)).is_null()
	assert_int(CanvasForms._wash(ctx, Vector2.ZERO, 300.0, 1.0, 10, {}, CastLife.zone_of(ctx))).is_equal(1)
	assert_int(int(away.get_meta(&"n"))).is_equal(1)
	away.global_position = Vector2(60, 0)
	var spot := FoeSpot.pick(ctx, Vector2.ZERO, 300.0, 40.0, Vector2.ZERO)
	away.global_position = Vector2(-260, 0)
	assert_int(spot._hit(ctx, 10, 0.0, true)).is_equal(1)
	assert_int(int(away.get_meta(&"n"))).is_equal(2)
