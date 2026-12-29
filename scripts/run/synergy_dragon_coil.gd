class_name SynergyDragonCoil
extends SynergyEffect
## 짝패 울돌목의 용 (32, 메인 12-26): 반격이 성공하면 흰 물살이 GATHER초 그 자리로 모이고, 해룡 한 마리가 솟아 반지름 reach 안을 나선으로 휘감고 물로 부서진다.
## 해룡참을 다시 부르지 않는다. 이미 있는 용 그림(InkDragonFx)·물마루(FanWaveFx)만 쓴다. 용 둘 = 뒤쪽(적 아래 층, 기본)과 앞쪽 머리(적 위 층, 대장 몸은 COVER_MAX초만 덮고 내려감).
## 피해는 용이 지나는 때 (그림이 닿는 틀) 반지름 안 적에게 한 번: 해룡참 피해 × ratio × 덧타 몫.

@export var trigger_slot: StringName = &"counter"
## 반격 흰 쓸기가 지나간 뒤에 모이기 시작 (초).
@export var delay: float = 0.3
@export var gather: float = 0.2
@export var reach: float = 300.0
@export var arc_deg: float = 330.0
@export var sweep: float = 0.5
@export var ratio: float = 0.5
## 대장 몫 배 (대장은 한 번만 맞아 졸병 떼보다 몫이 작다).
@export var boss_k: float = 1.0
@export var lock: float = 3.0
@export var label: String = ""
@export var color: Color = Color(0.55, 0.85, 1.0)

const FRONT_Z := 12
const COVER_MAX := 0.1
const STEP := 0.05
const STRANDS := 6
const KEY := &"syn_dragon_coil"
const PENDING := &"syn_dragon_pending"  ## 첫 벰이 빗나간 반격 (이 시전이 맞히면 그때 용)


## 반격이 정말 맞힌 뒤에만 용이 나간다 (헛반격은 3초 쉼도 먹지 않는다, 아스트라 12-27 9번).
func after_cast(ctx: SkillContext, run: SkillRun) -> void:
	if run != null and run.hits > 0:
		_start(ctx)
	elif ctx != null and ctx.player != null and _is_trigger(ctx):  # 다른 기술의 시전은 표를 덮지 않는다 (아스트라 12-27 4번)
		ctx.player.set_meta(PENDING, ctx)  # 첫 벰이 빗나갔다: 이 반격의 첫 실제 명중 때 나간다 (on_hit)


func on_hit(ctx: SkillContext, _en: Enemy, _dmg: int) -> void:
	if ctx == null or ctx.player == null or not ctx.player.has_meta(PENDING) or ctx.player.get_meta(PENDING) != ctx:
		return
	ctx.player.remove_meta(PENDING)  # 시전당 한 번
	_start(ctx)


## 이 짝패의 기술(반격)이 낸 시전인가.
func _is_trigger(ctx: SkillContext) -> bool:
	var kit := ctx.player.hero.kit if ctx.player.hero != null else null
	var trig: SkillDef = kit.get(trigger_slot) as SkillDef if kit else null
	return trig != null and ctx.skill != null and ctx.skill.id == trig.id


func _start(ctx: SkillContext) -> void:
	var kit := ctx.player.hero.kit if ctx != null and ctx.player != null and ctx.player.hero != null else null
	var trig: SkillDef = kit.get(trigger_slot) as SkillDef if kit else null
	var tap := kit.tap as HaeryongSkill if kit else null
	if trig == null or tap == null or tap.fan == null or ctx.skill == null or ctx.skill.id != trig.id:
		return
	var now := SynergyMark.now()
	if float(ctx.player.get_meta(KEY, -INF)) > now:
		return
	ctx.player.set_meta(KEY, now + lock)
	if ctx.fx and label != "":
		ctx.fx.add_label(ctx.player.global_position - Vector2(0, 120), label, color)
	var gen := CastLife.zone_of(ctx)
	TickDelay.after(ctx.player, delay, func() -> void: _gather(ctx, tap, gen))


func _alive(ctx: SkillContext, gen: int) -> bool:
	return not ctx.stopped and not CastLife.over(ctx, gen)  # 영웅이 서 있고 시전 때의 구역 그대로


## 흰 물살이 둘레에서 가운데로 모인다.
func _gather(ctx: SkillContext, tap: HaeryongSkill, gen: int) -> void:
	if not _alive(ctx, gen):
		return
	var center := ctx.player.global_position
	var dir := _aim(ctx, center)
	var tex := Feedback.feel_data().stroke_art
	for i in STRANDS:
		var a := dir.rotated(TAU * (i + 0.5) / float(STRANDS))
		Feedback.vfx_strip(tex, center + a * reach * 0.9, center + a * 40.0, 22.0, gather + 0.1, gather, 1.0)
	TickDelay.after(ctx.player, gather, func() -> void: _rise(ctx, tap, dir, gen))


func _aim(ctx: SkillContext, center: Vector2) -> Vector2:
	var best: Enemy = null
	for en in ctx.enemies_in_radius(center, reach):
		if best == null or en.global_position.distance_squared_to(center) < best.global_position.distance_squared_to(center):
			best = en
	return (best.global_position - center).normalized() if best != null and best.global_position.distance_squared_to(center) > 1.0 else ctx.player.facing


func _data() -> InkDragonData:
	var d := YiFinisherFrame.get_default().clean_dragon.live().duplicate() as InkDragonData
	d.fresh_look = null
	d.sweep_time = sweep
	d.rise = 1.0  # 안쪽에서 바깥으로 풀리는 나선
	d.rise_from = 0.4  # 반지름 120 안쪽에서 300 바깥으로 (120/300)
	d.coil_k = 1.0
	d.dry_time = 0.45  # 걷힐 때 남색·흰 파도 그대로 머리부터 꼬리로 마른다 (긴 몸이라 해룡참보다 조금 길게)
	d.coil_turn = 0.0
	d.wobble_px = 0.0
	return d


func _rise(ctx: SkillContext, tap: HaeryongSkill, dir: Vector2, gen: int) -> void:
	if not _alive(ctx, gen):
		return
	var center := ctx.player.global_position
	var d := _data()
	var r := reach / maxf(d.radius_k, 0.1)
	var back := InkDragonFx.spawn(ctx, d, center, dir, r, arc_deg, tap.vfx_level)
	var d2 := d.duplicate() as InkDragonData
	d2.body_len = 0.12  # 앞쪽 = 머리와 목만
	var front := InkDragonFx.spawn(ctx, d2, center, dir, r, arc_deg, tap.vfx_level)
	for fx: InkDragonFx in [back, front]:
		if fx == null:
			continue
		fx.remove_from_group(InkDragonFx.GROUP)
		YiSwingStroke.brush_node(fx)
	if front != null:
		front.z_as_relative = false
		front.z_index = FRONT_Z
		_guard(ctx, front, 0.0, gen)
	var half := deg_to_rad(arc_deg) * 0.5
	var side := back.side if back != null else InkDragonFx.sweep_side(dir, half)
	var dmg := _damage(tap)
	var first := true
	var stand := center  # 용이 솟은 자리 (닿는 순간에도 이 자리에서 잰다)
	for en in ctx.enemies_in_radius(center, reach + 20.0):
		var off := en.global_position - center
		var rel := dir.angle_to(off) if off.length_squared() > 1.0 else 0.0
		if absf(rel) > half:  # 그림은 arc_deg뿐: 부채 밖은 용이 안 지나간다
			continue
		var who := en.get_instance_id()
		var lead := first
		first = false
		TickDelay.after(ctx.player, InkDragonFx.pass_time(d, dir, half, rel) + 0.04, func() -> void:
			if not _alive(ctx, gen):
				return
			var t := instance_from_id(who) as Enemy
			if t != null and is_instance_valid(t) and _inside(t, stand, dir, half):  # 닿는 순간 다시 확인: 그새 빠졌으면 빗나간다
				ctx.hit(t, maxi(roundi(dmg * (boss_k if t.data != null and t.data.is_boss else 1.0)), 1), lead))
	TickDelay.after(ctx.player, sweep, func() -> void: _burst(ctx, tap, center, dir, gen))


func _inside(t: Enemy, stand: Vector2, dir: Vector2, half: float) -> bool:
	var off := t.global_position - stand
	return off.length() <= reach + 20.0 + 40.0 and (off.length_squared() < 1.0 or absf(dir.angle_to(off)) <= half + 0.1)


## 해룡참 피해 × ratio × 덧타 몫 (성장·경지 반영).
func _damage(tap: HaeryongSkill) -> int:
	var s := SkillGrowthData.get_default().scaled_def(tap) as HaeryongSkill
	var shots := 1.0 + float(maxi(s.beats - 1, 0)) * s.beat_ratio
	return maxi(roundi(float(s.damage) * shots * ratio), 1)


## 앞쪽 용 머리가 대장 몸을 COVER_MAX초 넘게 덮으면 적 아래 층으로 내린다.
func _guard(ctx: SkillContext, front: InkDragonFx, covered: float, gen: int) -> void:
	var who := front.get_instance_id()  # 람다가 지워진 용을 쥐면 오류 줄이 남는다: 번호로
	TickDelay.after(ctx.player, STEP, func() -> void:
		var f := instance_from_id(who) as InkDragonFx
		if f == null or not _alive(ctx, gen):
			return
		var head := f.global_position + f.point(minf(f.head_p(), 1.0))
		var c := covered
		for en in ctx.enemies_in_radius(head, 400.0):
			if en.data != null and en.data.is_boss and head.distance_to(en.global_position) < en.body_radius * en.size_mult:
				c += STEP
				break
		if c >= COVER_MAX:
			f.z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
			return
		_guard(ctx, f, c, gen))


## 용이 걷힌다: 남색·흰 물결이 머리부터 꼬리로 마른다 (dry_time). 따로 그리는 덩이·획은 없다 (잿빛 모난 고리가 남던 것을 뺌, 사용자 12-26 '울돌목 회색').
func _burst(ctx: SkillContext, tap: HaeryongSkill, center: Vector2, dir: Vector2, gen: int) -> void:
	if not _alive(ctx, gen) or tap.fan == null:
		return
	if tap.fan.burst_vfx != null:
		Feedback.vfx_burst(tap.fan.burst_vfx, center, dir, tap.vfx_level, reach * 0.5)
