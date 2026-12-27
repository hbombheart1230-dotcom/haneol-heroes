class_name TrailDamageRig
extends CardsV4Rig
## 도우미 (시험 없음): 벽력돌파 변형의 총 피해. 끌어오기가 승패를 가르므로 졸병도 진짜로 끌려오게 (물리 켬, 쫓지는 않음). 지대가 다 사라질 때까지 돌린다.

const DT := 1.0 / 60.0
var spots := 6  ## 대장이 서는 자리 수 (여섯이면 배율이 크게 흔들려 수치를 정할 때는 24)
const CARDS := {&"trail_power": 3, &"trail_wide": 3}  ## 완성 패는 게임처럼 한 번: 변형은 고를 때 함께 얹힌다
const BODY := 120  ## 쓰러지는 때를 어림할 졸병 체력
const PATH := 260.0  ## 내달린 길의 길이 (px, 끝 = 원점)

var slot := &"dash"
var cards := CARDS
var chase := false  ## 졸병도 영웅을 쫓아 움직이고 친다 (영웅은 무적)
var pinned := false  ## 첫 적을 선 자리에 붙들어 둔다 (타를 피하지 못한다: 다 맞았을 때의 피해)
var run_seed := 3
var _dealt := 0
var _thunder := 0  # 변형 쪽만 맞다: 완성의 지대는 천둥이 다 치기 전에 돌기 시작한다
var _worn := {}  # 적 → 받은 피해
var _down_at := PackedFloat32Array()  # 졸병 체력이 BODY였다면 쓰러졌을 때 (초)
var _clock := 0.0


## 길 옆 여러 자리(spots)에 선 대장 하나 (내달려 지나친 대장). 영웅은 자리마다 다른 쪽으로 걷고 대장은 쫓아온다. 반환: 자리마다 [총 피해, 천둥 몫].
func _on_boss(form: StringName) -> Array:
	var out := []
	for i in spots:
		var at := Vector2(-220.0 + 200.0 * i / (spots - 1), (40.0 + 12.0 * (i % 3)) * (1.0 if i % 2 == 0 else -1.0))
		run_seed = 101 + i
		var got := await _total(form, [[at, BOSS]], Vector2.from_angle(TAU * i / spots + 1.9) * 190.0)
		out.append([got, _thunder])
	run_seed = 3
	print("[form-dmg] %s 대장 자리마다 %s" % [form if form != &"" else &"완성", out])
	return out


static func _sum(rows: Array) -> int:
	return rows.reduce(func(n: int, r: Array) -> int: return n + int(r[0]), 0)


## 다 맞은 자리의 피해: 자리 여덟의 합은 대장이 어느 타를 피했나에 0.8~1.25배로 흔들린다 (12-26). 합은 24자리로 잴 때만 본다.
static func _best(rows: Array) -> int:
	return rows.reduce(func(n: int, r: Array) -> int: return maxi(n, int(r[0])), 0)


## form = 변형 패 (빈 이름이면 완성). walk = 영웅이 걷는 속도 (대장이 쫓아온다).
func _total(form: StringName, foes: Array, walk: Vector2 = Vector2.ZERO) -> int:
	for e: Variant in enemies:  # 앞 판의 적과 영웅이 새 판의 적을 막거나 밀지 않게 치운다
		if is_instance_valid(e):
			e.free()
	enemies.clear()
	for c in get_children():
		if c is DamageZone:
			c.free()  # 시간이 다 되어 끊긴 앞 판의 지대
	if is_instance_valid(player):
		player.free()
	_worn.clear()
	_down_at = PackedFloat32Array()
	_clock = 0.0
	SynergyState.reset()
	var all := cards.duplicate()
	if form == &"" or _card(GW, form).side == &"":  # 견주는 쪽 (완성만, 짝패)은 완성 패를 여기서 얹는다
		all[FormSides.base_of(GW, slot).id] = 1
	if form != &"":
		all[form] = 1
	var rb := _build(GW, all)
	player.facing = Vector2.RIGHT
	_dealt = 0
	_thunder = 0
	for f in foes:
		var e := _foe(f[0], f[1])
		e.target = player if e.data.is_boss or chase else null
		e.ai_seed = run_seed * 31 + enemies.size()  # 완성과 변형이 같은 싸움을 하게 (박지 않으면 같은 자리도 돌릴 때마다 달랐다)
		if not e.data.is_boss and not chase:
			e.attack = null
		e.set_physics_process(true)
		e.health.damaged.connect(func(_a: Variant, _b: Variant, _c: Variant, _d: Variant, _e: Variant, applied: int) -> void:
			_dealt += applied
			var was := int(_worn.get(e, 0))
			_worn[e] = was + applied
			if was < BODY and was + applied >= BODY:
				_down_at.append(_clock))
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	var d := SkillGrowthData.get_default().scaled_def(rb.hero.kit.get(slot) as SkillDef)
	if d is ThunderTrailSkill:
		d.min_length = PATH
	ctx.skill = d
	if chase:
		player.grant_invulnerability(1000.0)
	FightRng.seed_run(run_seed)
	VfxRng.seed_for_test(run_seed)
	seed(run_seed)
	await get_tree().physics_frame
	SynergyState.on_cast(ctx, 1.0)  # 짝패
	var run := d.cast(ctx, 1.0)
	var zone: DamageZone = null
	for i in 600 if slot == &"dash" else 200:
		await get_tree().physics_frame
		_clock += DT
		player.global_position += walk * DT
		if pinned:
			enemies[0].global_position = foes[0][0]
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
