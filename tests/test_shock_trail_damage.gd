extends CardsV4Rig
## '벼락 밴 길'의 자리 (메인 12-26): 흩어진 떼에서는 완성보다 낫고, 뭉친 떼에서는 조금 약해도 되고, 대장 하나에게는 약하다.
## 끌어오기가 승패를 가르므로 졸병도 진짜로 끌려오게 (물리 켬, 쫓지는 않음). 지대가 다 사라질 때까지 돌린다.

const DT := 1.0 / 60.0
const CARDS := {&"trail_power": 3, &"trail_wide": 3, &"major_field": 1}
const PATH := 260.0  ## 내달린 길의 길이 (px, 끝 = 원점)

var _dealt := 0
var _thunder := 0


func _total(form: bool, foes: Array) -> int:
	enemies.clear()
	var all := CARDS.duplicate()
	if form:
		all[&"trail_spread"] = 1
	var rb := _build(GW, all)
	player.facing = Vector2.RIGHT
	_dealt = 0
	_thunder = 0
	for f in foes:
		var e := _foe(f[0], f[1])
		e.target = player if e.data.is_boss else null
		if not e.data.is_boss:
			e.attack = null
		e.set_physics_process(true)
		e.health.damaged.connect(func(_a: Variant, _b: Variant, _c: Variant, _d: Variant, _e: Variant, applied: int) -> void: _dealt += applied)
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	var d := SkillGrowthData.get_default().scaled_def(rb.hero.kit.dash) as ThunderTrailSkill
	d.min_length = PATH
	ctx.skill = d
	VfxRng.seed_for_test(3)
	seed(3)
	await get_tree().physics_frame
	var run := d.cast(ctx, 1.0)
	var zone: DamageZone = null
	for i in 600:
		await get_tree().physics_frame
		if not run.finished:
			run.tick(DT)
		for e: Enemy in enemies:
			BossShake.tick(e)
		if zone == null:
			for c in get_children():
				zone = c as DamageZone if c is DamageZone else zone
		elif not is_instance_valid(zone) or zone.is_queued_for_deletion():
			break
		if is_instance_valid(zone) and zone.ticks == 0:
			_thunder = _dealt
	VfxRng.reset()
	for e: Enemy in enemies:
		e.set_physics_process(false)
	return _dealt


func test_sweeps_scattered_foes_and_is_weaker_on_a_lone_boss() -> void:
	SkillGrowthData.mode = 0
	var tight := []  # 길 가까이 뭉친 떼
	var broad := []  # 길 양옆으로 흩어진 떼
	for i in 10:
		var x := -240.0 + 24.0 * i
		tight.append([Vector2(x, (30.0 + 12.0 * (i % 3)) * (1.0 if i % 2 == 0 else -1.0)), SOLDIER])
		broad.append([Vector2(x, (110.0 + 40.0 * (i % 4)) * (1.0 if i % 2 == 0 else -1.0)), SOLDIER])
	var one := [[Vector2(60, 30), BOSS]]
	var k := {}
	for row: Array in [["흩어진 떼 열", broad], ["뭉친 떼 열", tight], ["대장 하나", one], ["대장과 흩어진 떼", one + broad]]:
		var full := await _total(false, row[1])
		var thunder := _thunder
		var form := await _total(true, row[1])
		k[row[0]] = float(form) / maxi(full, 1)
		print("[form-dmg] trail_spread %s 완성 %d (천둥 %d) 변형 %d (천둥 %d) %.2f배" % [row[0], full, thunder, form, _thunder, k[row[0]]])
	assert_float(k["흩어진 떼 열"]).is_between(1.2, 1.3)
	assert_float(k["뭉친 떼 열"]).is_between(0.8, 1.3)
	assert_float(k["대장 하나"]).is_between(0.7, 0.85)
