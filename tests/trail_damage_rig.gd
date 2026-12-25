class_name TrailDamageRig
extends CardsV4Rig
## 도우미 (시험 없음): 벽력돌파 변형의 총 피해. 끌어오기가 승패를 가르므로 졸병도 진짜로 끌려오게 (물리 켬, 쫓지는 않음). 지대가 다 사라질 때까지 돌린다.

const DT := 1.0 / 60.0
const CARDS := {&"trail_power": 3, &"trail_wide": 3, &"major_field": 1}
const PATH := 260.0  ## 내달린 길의 길이 (px, 끝 = 원점)

var _dealt := 0
var _thunder := 0


## form = 변형 패 (빈 이름이면 완성). walk = 영웅이 걷는 속도 (대장이 쫓아온다).
func _total(form: StringName, foes: Array, walk: Vector2 = Vector2.ZERO) -> int:
	enemies.clear()
	var all := CARDS.duplicate()
	if form != &"":
		all[form] = 1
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
		player.global_position += walk * DT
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
