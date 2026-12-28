extends FormGroundRig
## 사임당 매화 변형 (32). 변형을 안 고른 완성과 견줘 튀는 꽃잎은 떼에서, 꽃비는 대장에서 1.2~1.3배, 반대쪽은 0.7~0.85배 (메인 12-26). [form-ground] 줄에 수를 남긴다.

const SWEEP := &"plum_branch"
const FOCUS := &"plum_rain"
const ELITE := preload("res://data/enemies/elite_warrior_captain.tres")


func test_each_side_wins_its_own_ground() -> void:
	await _compare(&"counter", SWEEP, FOCUS)


## 큰 나비까지 합해도 '완성 + 큰 나비'의 1.3배를 넘지 않고, 큰 나비 몫은 변형이 바꾸지 않는다.
func test_the_rain_does_not_go_around_the_butterfly_cap() -> void:
	var boss := [[Vector2(110, 0), UnframedBoss.of(BOSS)]]
	var full := await _dealt(&"counter", &"", boss)
	var rain := await _dealt(&"counter", FOCUS, boss)
	var full_fly := await _dealt(&"counter", &"", boss, 0.0, 40.0)
	var rain_fly := await _dealt(&"counter", FOCUS, boss, 0.0, 40.0)
	var k := float(rain_fly["대장"]) / float(full_fly["대장"])
	print("[form-ground] 큰 나비까지: 완성 %s, 완성+나비 %s, 꽃비 %s, 꽃비+나비 %s (%.2f배)" % [full, full_fly, rain, rain_fly, k])
	assert_int(int(full_fly["대장"])).is_greater(int(full["대장"]))
	assert_int(int(rain_fly["대장"]) - int(rain["대장"])).is_equal(int(full_fly["대장"]) - int(full["대장"]))
	assert_float(k).is_less_equal(1.3)


## 가지는 한 적에 한 번만, 340 안까지만 핀다.
func test_the_branch_blooms_once_on_each_foe() -> void:
	var rb := _full(&"counter", SWEEP)
	var s := rb.hero.kit.counter as PlumBlossomSkill
	_foe(Vector2(120, 0), SOLDIER)
	_foe(Vector2(250, 40), SOLDIER)
	_foe(Vector2(-420, 0), SOLDIER)
	ctx.skill = s
	PlumForms._leap(s, ctx, Vector2.ZERO, Vector2.ZERO)
	for i in 70:
		await get_tree().physics_frame
	assert_array(enemies.map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))).is_equal([1, 1, 0])


## 쏟아지기 0.1초 전에 못박은 자리를 떠난 대장은 큰 한 방을 피한다.
func test_a_foe_that_leaves_the_locked_spot_is_missed() -> void:
	for leaves in [false, true]:
		enemies.clear()
		var rb := _full(&"counter", FOCUS)
		var s := rb.hero.kit.counter as PlumBlossomSkill
		var boss := _foe(Vector2(110, 0), UnframedBoss.of(BOSS))
		ctx.skill = s
		PlumForms._rain(s, ctx, Vector2.ZERO, Vector2.ZERO)
		var t := 0.0
		for i in 60:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if leaves and t > PlumForms.RAIN[-1] - 0.06:
				boss.global_position = Vector2(-300, 0)
		assert_int(int(boss.get_meta(&"n"))).is_equal(2 if leaves else 3)
		player.free()


## 노리던 적이 사라지면 남은 타는 그 적이 사라진 자리에 떨어진다: 그림이 자리를 몇 번 읽었든 같다.
func test_a_vanished_foe_leaves_the_same_spot_whether_drawn_or_not() -> void:
	var spots: Array[Vector2] = []
	for drawn in [false, true]:
		enemies.clear()
		_full(&"counter", FOCUS)
		var f := _foe(Vector2(100, 0), SOLDIER)
		var spot := FoeSpot.pick(ctx, Vector2.ZERO, 300.0, 40.0, Vector2.ZERO)
		f.global_position = Vector2(140, 30)
		if drawn:
			assert_vector(spot.at).is_equal(Vector2(140, 30))
		f.global_position = Vector2(180, 60)
		enemies.clear()
		f.free()
		spots.append(spot.at)
		player.free()
	assert_vector(spots[0]).is_equal(Vector2(180, 60))
	assert_vector(spots[1]).is_equal(spots[0])


## 꽃은 가지 끝 셋까지, 그 적이 맞는 순간에는 이미 활짝 피어 있고, 마지막 타 뒤 곧 다 걷힌다.
func test_three_blooms_at_most_open_by_the_hit() -> void:
	_full(&"counter", SWEEP)
	for i in 14:
		_foe(Vector2.from_angle(i * 2.4) * (90.0 + 15.0 * i), SOLDIER)
	var foes: Array[Enemy] = []
	foes.assign(enemies)
	var hops := PlumForms.plan(foes, Vector2.ZERO)
	var ends := SaPlumFormFx.tips(hops)
	assert_int(ends.size()).is_equal(3)
	for i in ends:
		assert_bool(hops.all(func(h: Array) -> bool: return int(h[3]) != i)).is_true()
	assert_int(SaPlumFormFx.tips(hops.slice(0, 1)).size()).is_equal(1)
	assert_float(SaPlumFormFx.OPEN).is_less(PlumForms.HOP)
	var sk := PlumBlossomSkill.new()
	sk.wind_share = 0.3
	assert_float(PlumTree.start(ctx, sk, Vector2.ZERO, 2).burst_at).is_equal(INF)  # 완성 전에는 한꺼번에 피지 않는다
	sk.petal_hops = 2
	for ratio: float in [0.0, 1.0]:  # 완성과 튀는 꽃잎: 가지 테가 그대로 서고, 마지막에 한꺼번에 피었다가 자리의 수명 안에 걷힌다
		sk.branch_ratio = ratio
		var tree := PlumTree.start(ctx, sk, Vector2.ZERO, 2)
		assert_int(tree._clumps.size()).is_equal(3)
		assert_float(tree.burst_at).is_greater(sk.wind_at)
		assert_float(tree._bare()).is_less(1.75)
		assert_float(tree.life()).is_greater_equal(tree._bare())
		assert_int(tree.blossoms().size()).is_equal(12)
	sk.rain_ratio = 1.0  # 꽃비는 꽃잎이 센 적에게 모인다: 흩지 않는다
	sk.branch_ratio = 0.0
	assert_float(PlumTree.start(ctx, sk, Vector2.ZERO, 2).burst_at).is_equal(INF)
	assert_float(SaPlumFormFx.LEAP_DRY).is_less(0.4)


## 첫 줄기는 그 적에게 가장 가까운 꽃에서 떠나되 코앞의 꽃은 건너뛴다. 가지 테가 없으면 매화 가운데.
func test_the_petals_leave_from_the_ring() -> void:
	var roots := PackedVector2Array([Vector2(300, 0), Vector2(0, 300), Vector2(-300, 0)])
	assert_vector(SaPlumFormFx.root_of(Vector2(150, 20), Vector2.ZERO, roots)).is_equal(Vector2(300, 0))
	assert_vector(SaPlumFormFx.root_of(Vector2(280, 0), Vector2.ZERO, roots)).is_equal(Vector2(0, 300))
	assert_vector(SaPlumFormFx.root_of(Vector2(280, 0), Vector2(5, 5), PackedVector2Array())).is_equal(Vector2(5, 5))


## 영웅이 쓰러지거나 구역을 넘기면 두 변형 모두 남은 타가 없다: 꽃잎이 닿기 전 (0틀)에도, 치는 가운데에도.
func test_forms_stop_when_the_hero_falls() -> void:
	for row: Array in [[SWEEP, 0], [SWEEP, 24], [FOCUS, 0], [FOCUS, 24]]:
		enemies.clear()
		var rb := _full(&"counter", row[0])
		var s := rb.hero.kit.counter as PlumBlossomSkill
		for i in 8:
			_foe(Vector2(60 + 35 * i, 0), SOLDIER)
		ctx.skill = s
		PlumForms.after(s, ctx, Vector2.ZERO, 0.1)
		for i in int(row[1]):
			await get_tree().physics_frame
		var was: int = enemies.reduce(func(n: int, e: Enemy) -> int: return n + int(e.get_meta(&"n")), 0)
		assert_bool(was > 0).is_equal(int(row[1]) > 0)
		(player.get_node("Health") as Health).current = 0
		for i in 60:
			await get_tree().physics_frame
		assert_int(enemies.reduce(func(n: int, e: Enemy) -> int: return n + int(e.get_meta(&"n")), 0)).override_failure_message("%s %d틀" % row).is_equal(was)
		for e: Enemy in enemies:
			e.free()
		player.free()


## 기술을 내고 멀리 내달려도 낸 자리에서 재니 빈손이 아니고, 쓰러지면 남은 타가 안 나간다.
func test_running_off_keeps_the_strike_and_dying_ends_it() -> void:
	var got := []
	for how: String in ["서서", "내달려", "쓰러져"]:
		enemies.clear()
		var plain := _full(&"counter", &"")
		var boss := _foe(Vector2(110, 0), UnframedBoss.of(BOSS))
		var base := await _run_off(plain, how)
		_sweep(boss)
		enemies.clear()
		var rb := _full(&"counter", FOCUS)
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
	var d := rb.hero.kit.counter as SkillDef
	ctx.skill = d
	var run := d.cast(ctx, 1.0)
	for i in 192:
		await get_tree().physics_frame
		if i == 6 and how == "내달려":
			player.global_position = Vector2(-420, 0)
		if i == 6 and how == "쓰러져":
			player.health.current = 0
		if run and not run.finished:
			run.tick(1.0 / 60.0)
	VfxRng.reset()
	return int((enemies[0] as Enemy).get_meta(&"raw"))


## 고를 때만 화면 안: 고른 뒤 화면 밖이 된 적도 꽃잎·나비가 닿으면 맞는다. 처음부터 화면 밖이면 고르지 않는다 (사용자 12-27).
func test_a_foe_that_slips_off_the_screen_is_still_hit() -> void:
	var pair := SA.upgrade_pool.synergies.filter(func(s: SynergyDef) -> bool: return s.id == &"sa_pair_ink")[0].effect as SynergyInkButterfly
	for form: StringName in [SWEEP, FOCUS, &"critter_flutter", &"major_focus", &"pair_ink"]:
		for seen_first: bool in [true, false]:
			enemies.clear()
			var rb := _build(SA, {} if form == &"pair_ink" else {form: 1})
			var away := form == &"pair_ink" and not seen_first
			var root := _foe(Vector2(-150 if away else 60, 0), SOLDIER)
			var foe := _foe(Vector2(300 if away else 170, 0), UnframedBoss.of(BOSS) if away else ELITE)  # 보였다면 먼저 골랐을 적
			var cam := Camera2D.new()
			add_child(cam)
			cam.make_current()
			var half := get_viewport().get_visible_rect().size.x * 0.5
			var hidden := Vector2(100.0 - half, 0)  # 오른쪽 끝이 100: root만 보인다
			cam.global_position = Vector2.ZERO if seen_first else hidden
			cam.reset_smoothing()
			await get_tree().process_frame
			await get_tree().process_frame
			assert_bool(StrongestFoe.seen(foe)).is_equal(seen_first)
			if form == SWEEP:
				ctx.skill = rb.hero.kit.counter
				PlumForms._leap(ctx.skill as PlumBlossomSkill, ctx, Vector2.ZERO, Vector2.ZERO)
			elif form == FOCUS:
				ctx.skill = rb.hero.kit.counter
				PlumForms._rain(ctx.skill as PlumBlossomSkill, ctx, Vector2.ZERO, Vector2.ZERO)
			elif form == &"major_focus":
				ctx.skill = rb.hero.kit.tap
				CritterForms.start(ctx.skill as CritterSkill, ctx)
			elif form == &"pair_ink":
				ctx.skill = rb.hero.kit.dash
				pair.rise(ctx, PackedVector2Array([Vector2(-100, 0), Vector2(100, 0)]), Vector2.ZERO)
			else:
				ctx.skill = rb.hero.kit.tap
				CritterForms.spread(ctx.skill as CritterSkill, ctx, root)
			cam.global_position = hidden
			cam.reset_smoothing()
			for i in 100:
				await get_tree().physics_frame
			assert_bool(StrongestFoe.seen(foe)).is_false()
			assert_bool(int(foe.get_meta(&"n")) > 0).override_failure_message("%s %s" % [form, seen_first]).is_equal(seen_first)
			cam.free()
			for e: Enemy in enemies:
				e.free()
			player.free()


## 꽃비의 때: 꽃잎마다 다 모인 뒤에 떠나고, 떠난 뒤에 닿고, 맞는 순간을 넘기지 않는다. 덩이는 화면 안으로 내려오되 발치까지는 안 온다.
func test_the_rain_gathers_then_falls_then_lands_on_the_hit() -> void:
	for i in 11:
		var late := i / 10.0
		var leave := SaPlumFormFx.leave_at(late)
		assert_float(SaPlumFormFx.GATHER * late + SaPlumFormFx.RISE).is_less(leave)
		assert_float(SaPlumFormFx.land_at(late) - leave).is_greater(0.1)
		assert_float(SaPlumFormFx.land_at(late)).is_less_equal(PlumForms.RAIN[-1])
	for half: float in [60.0, 97.5, 162.0]:
		var free := SaPlumFormFx.over_head(half)
		assert_float(SaPlumFormFx.ball_y(half)).is_equal(free)  # 카메라가 없으면 머리 위
		assert_float(SaPlumFormFx.ball_y(half, -2000.0)).is_equal(free)
		assert_float(SaPlumFormFx.ball_y(half, -10.0)).is_equal(-1.6 * half)
		assert_float(SaPlumFormFx.ball_y(half, free - 80.0)).is_equal_approx(minf(free + 100.0, maxf(free, -1.6 * half)), 0.01)
