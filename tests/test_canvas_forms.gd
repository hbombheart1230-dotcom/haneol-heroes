extends CardsV4Rig
## 사임당 화폭 변형 (32). 변형을 안 고른 완성과 견줘 겹화폭은 떼에서, 조이는 화폭은 대장에서 1.2~1.3배, 반대쪽은 0.7~0.85배 (메인 12-26). [canvas-form] 줄에 수를 남긴다.

const SWEEP := &"canvas_unroll"
const FOCUS := &"canvas_clamp"


func before_test() -> void:
	super()
	SkillGrowthData.mode = 0


func _ring(n: int, near: float) -> Array:
	var out := []
	for i in n:
		out.append([Vector2.from_angle(TAU * i / n + 0.2) * (near + 85.0 * (i % 2)), SOLDIER])
	return out


## 두 줄을 다 채운 화폭 (완성이 저절로 붙는다)에 변형 하나.
func _full(form: StringName) -> RunBuild:
	var rb := _build(SA)
	for row in [&"wide", &"many"]:
		var c := rb.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == &"charge")[0] as UpgradeDef
		for i in SkillRows.full():
			rb.apply(c)
	if form != &"":
		rb.apply(_card(rb.hero, form))
	return rb


## 한 번 펼쳐 {모두, 대장(첫 적)} 받은 피해. walk = 대장이 옆으로 걷는 속도.
func _dealt(form: StringName, foes: Array, walk: float = 0.0) -> Dictionary:
	enemies.clear()
	var rb := _full(form)
	for f: Array in foes:
		_foe(f[0], f[1])
	VfxRng.seed_for_test(3)
	FightRng.seed_run(3)
	var d := rb.hero.kit.charge as SkillDef
	ctx.skill = d
	var run := d.cast(ctx, 1.0)
	for i in 270:
		await get_tree().physics_frame
		if walk > 0.0 and not (enemies[0] as Enemy).is_stunned():
			(enemies[0] as Enemy).global_position.x += walk / 60.0
		if run and not run.finished:
			run.tick(1.0 / 60.0)
	VfxRng.reset()
	var sum := 0
	var first := int((enemies[0] as Enemy).get_meta(&"raw"))
	for e: Enemy in enemies:
		sum += int(e.get_meta(&"raw"))
		e.free()
	for c in get_children():
		if c is DamageZone or c is CanvasSwirl or c is WaveRake or c is SaCanvasFormFx:
			c.free()
	player.free()
	return {"모두": sum, "대장": first}


func test_each_side_wins_its_own_ground() -> void:
	var boss := [Vector2(110, 0), UnframedBoss.of(BOSS)]
	var grounds := {"떼": _ring(12, 110.0), "대장": [boss], "섞임": [boss] + _ring(12, 110.0)}
	for g: String in grounds:
		var full := await _dealt(&"", grounds[g])
		for form in [SWEEP, FOCUS]:
			var got := await _dealt(form, grounds[g])
			var k := float(got["모두"]) / maxf(full["모두"], 1.0)
			print("[canvas-form] %s %s 완성 %s → %s (모두 %.2f배, 대장 %.2f배)" % [form, g, full, got, k, float(got["대장"]) / maxf(full["대장"], 1.0)])
			if g == "섞임":
				continue
			var own: bool = (form == SWEEP) == (g == "떼")
			assert_float(k).override_failure_message("%s %s %.2f" % [form, g, k]).is_between(1.18 if own else 0.68, 1.32 if own else 0.87)


## 풀리는 먹은 끝(340 안)까지만, 한 적은 한 번만.
func test_unroll_hits_each_foe_once_inside_the_picture() -> void:
	var rb := _full(SWEEP)
	var s := rb.hero.kit.charge as CanvasSkill
	_foe(Vector2(120, 0), SOLDIER)
	_foe(Vector2(0, -300), SOLDIER)
	_foe(Vector2(-390, 0), SOLDIER)
	ctx.skill = s
	CanvasForms._unroll(s, ctx, Vector2.ZERO, minf(s.radius_for(1.0), FoeSpot.SEEK))
	for i in 40:
		await get_tree().physics_frame
	assert_array(enemies.map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))).is_equal([1, 1, 0])


## 조이기 0.1초 전에 못박은 자리를 떠난 대장은 안 맞고, 서 있으면 세 번 맞는다.
func test_a_foe_that_leaves_the_locked_spot_is_missed() -> void:
	for leaves in [false, true]:
		enemies.clear()
		var rb := _full(FOCUS)
		var s := rb.hero.kit.charge as CanvasSkill
		var boss := _foe(Vector2(110, 0), UnframedBoss.of(BOSS))
		ctx.skill = s
		CanvasForms._clamp(s, ctx, Vector2.ZERO, 340.0)
		var t := 0.0
		for i in 60:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if leaves and t > CanvasForms.BEATS[-1] - 0.06:
				boss.global_position = Vector2(-300, 0)
		assert_int(int(boss.get_meta(&"n"))).is_equal(2 if leaves else 3)
		player.free()
