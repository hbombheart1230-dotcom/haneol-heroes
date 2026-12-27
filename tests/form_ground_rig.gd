class_name FormGroundRig
extends CardsV4Rig
## 도우미 (시험 없음): 변형 한 쌍을 두 변형의 바탕인 완성만 얹은 것(예전에 저절로 붙던 모습, 판에서는 12-27부터 안 나온다)과 견준다 (메인 12-26). 쓸어버리기는 떼에서, 몰아치기는 대장에서 1.2~1.3배, 반대쪽은 0.7~0.85배.
## 섞임과 걷는 대장은 [form-ground] 줄에 수만 남긴다.

const WALK := 150.0  ## 대장이 옆으로 걷는 px/초 (boss_general 걸음)

var hero: HeroData = SA
var frames := 270  ## 한 판의 틀 수


func before_test() -> void:
	super()
	SkillGrowthData.mode = 0


func _ring(n: int, near: float) -> Array:
	var out := []
	for i in n:
		out.append([Vector2.from_angle(TAU * i / n + 0.2) * (near + 85.0 * (i % 2)), SOLDIER])
	return out


## 두 줄을 다 채운 기술에 변형 하나 (빈 이름이면 바탕 완성만).
func _full(slot: StringName, form: StringName) -> RunBuild:
	var rb := _build(hero)
	for row in [&"wide", &"many"]:
		var c := rb.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == slot)[0] as UpgradeDef
		for i in SkillRows.full():
			rb.apply(c)
	var base := FormSides.base_of(rb.hero, slot)
	if form != &"":
		rb.apply(_card(rb.hero, form))
	elif base:
		rb.apply(base)
	return rb


## 한 번 내서 {모두, 대장(첫 적)} 받은 피해. walk = 대장이 옆으로 걷는 속도, held = 대장에게 모인 벌레 입 (0보다 크면 큰 나비도 나온다).
func _dealt(slot: StringName, form: StringName, foes: Array, walk: float = 0.0, held: float = 0.0) -> Dictionary:
	enemies.clear()
	var rb := _full(slot, form)
	for f: Array in foes:
		_foe(f[0], f[1])
	if held > 0.0:
		for i in 2:
			rb.apply(_card(rb.hero, &"critter_more"))
		_seat(rb.hero.kit.tap as CritterSkill, enemies[0], held)
	VfxRng.seed_for_test(3)
	FightRng.seed_run(3)
	var d := rb.hero.kit.get(slot) as SkillDef
	ctx.skill = d
	var run := d.cast(ctx, 1.0)
	for i in frames:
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
		if c is DamageZone or c is CanvasSwirl or c is WaveRake or c is PlumTree or c is SaCanvasFormFx or c is SaPlumFormFx or c is SummonCritter or c is TickDelay or c is SundialShade or c is SundialTurnFx or c is SundialStabFx or c is SundialForms.Omen or c is StarPopFx or c is StarGatherFx:
			c.free()
	player.free()
	return {"모두": sum, "대장": first}


## 풀벌레 둘을 적의 몸에 앉힌다 (물지는 않는다): 둘의 입을 더하면 held.
func _seat(s: CritterSkill, en: Enemy, held: float) -> void:
	for i in 2:
		var c := s.make_critter(ctx, SummonCritter.Kind.BUTTERFLY, null, 9.0, s.bites)
		c.pile_bites = roundi(held / 2.0)
		c.add_to_group(CritterSkill.GROUP)
		add_child(c)
		c.set_physics_process(false)
		c.global_position = en.global_position
		c.target = en


## 떼·대장·섞임·걷는 대장에서 견준다. 떼와 대장은 정한 배수 안이어야 한다.
## no_loss = 완성의 끝마무리에 피해가 없는 기술 (해시계의 남는 그늘은 느리게만): 반대쪽은 완성과 같다 (느려짐도 그대로, 메인 12-27).
func _compare(slot: StringName, sweep: StringName, focus: StringName, no_loss := false) -> void:
	var boss := [Vector2(110, 0), UnframedBoss.of(BOSS)]
	var grounds := {"떼": _ring(12, 110.0), "대장": [boss], "섞임": [boss] + _ring(12, 110.0), "걷는 대장": [boss]}
	for g: String in grounds:
		var walk := WALK if g == "걷는 대장" else 0.0
		var full := await _dealt(slot, &"", grounds[g], walk)
		for form: StringName in [sweep, focus]:
			var got := await _dealt(slot, form, grounds[g], walk)
			var k := float(got["모두"]) / maxf(full["모두"], 1.0)
			print("[form-ground] %s %s 완성 %s → %s (모두 %.2f배, 대장 %.2f배)" % [form, g, full, got, k, float(got["대장"]) / maxf(full["대장"], 1.0)])
			if g != "떼" and g != "대장":
				continue
			var own: bool = (form == sweep) == (g == "떼")
			assert_float(k).override_failure_message("%s %s %.2f" % [form, g, k]).is_between(1.15 if own else (0.98 if no_loss else 0.65), 1.35 if own else (1.05 if no_loss else 0.9))
