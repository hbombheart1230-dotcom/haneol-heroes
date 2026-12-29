class_name CanvasSkill
extends SkillDef
## 사임당 · 화폭 펼치기(가칭): 충전한 만큼 큰 화폭을 펼쳐 안의 적을 그림 속에 가두고(기절), 잠시 뒤 피해.

const RING_OVER := 0.3  ## 끝을 두른 먹 고리가 조임이 끝난 뒤 남는 초
const FLASH_OUT := 1.15  ## 다 모은 흰 고리는 먹 고리의 이만큼 바깥
const MARK_DRY := 2.5  ## 넓게를 고르면 먹 자국의 그림은 이만큼 빨리 마른다

@export var min_radius: float = 160.0
@export var max_radius: float = 320.0
@export var min_hold: float = 1.0
@export var max_hold: float = 2.5
@export var damage: int = 35
@export var delay: float = 0.6
@export_group("조이는 박자 (WaveRake, 해일검기와 같은 다단 타격)")
## 가둔 적을 squeeze_start초부터 squeeze_hits번 조인다: 간격이 타마다 squeeze_accel배로 짧아져 마지막 타가 delay초에 크게.
## 피해는 그대로 나눔. squeeze_hits 1이면 예전처럼 delay초에 한 번.
@export var squeeze_hits: int = 5
@export var squeeze_start: float = 0.12
@export var squeeze_accel: float = 0.75
## 마지막 타의 피해 비중 (앞 타는 1씩; WaveRake.plan).
@export var squeeze_last_weight: float = 2.5
@export_group("가두고 연타 (2026-12-04 사용자 B: \"가둬놓고 씨게 뚜까 패던가\")")
## 박자마다 (적이 아니라 화폭 하나에 한 번): 화폭 전체 먹 맥박 그림·짧은 멈춤·흔들림. 마지막 박자는 final_*.
## 박자 그림은 적·영웅 아래 층 (SkillArtLayer). 비면 박자 연출 없이 예전처럼 타만.
@export var beat_vfx: SkillVfxData
@export var beat_stop: float = 0.0
@export var beat_shake: float = 0.0
## 마지막 큰 한 방: 먹 터짐 그림·멈춤·흔들림·국악 소리, 가둔 적을 바깥으로 이만큼(px) 튕김 (넉백 면역 배율 그대로).
@export var final_vfx: SkillVfxData
@export var final_stop: float = 0.0
@export var final_shake: float = 0.0
@export var final_push: float = 0.0
@export var final_sfx: Array[StringName] = []
@export_group("모은 만큼 (사용자 2026-12-06 ② A+B)")
## 모으기 마디(0 조금·1 반·2 거의·3 다)마다 조이는 박자 수 (비면 squeeze_hits) — 총 피해는 그대로 나눔.
@export var hits_by_stage: PackedInt32Array = PackedInt32Array()
## 데이터의 squeeze_hits 처음 값. '화폭 · 조이기' 패가 squeeze_hits를 올린 만큼(squeeze_hits − 이 값) 마디 표 위에 더 조인다
## (패 설명 "한 번 더 조인다", 짝 피해 scale_with로 한 타 피해 그대로). 0이면 더하지 않음 (예전: 표가 있으면 패가 타수를 못 바꿈, 12-08 고침).
@export var squeeze_hits_base: int = 0
## 마디마다 끝난 자리에 남는 먹 자국 시간(초, 0이면 없음): 그 안 적 느림 mark_slow배, 피해 없음.
@export var mark_by_stage: PackedFloat32Array = PackedFloat32Array()
## 마디마다 끝을 두른 먹 고리에 안쪽으로 덧긋는 획 수 (굵기로 칸이 갈리게, 사용자 12-29. 비면 0)와 다 모았을 때 마지막 먹 터짐이 한 번 더 오는 초 (0이면 없음). 그림만.
@export var rim_by_stage: PackedFloat32Array = PackedFloat32Array()
@export var final_again: float = 0.0
@export var mark_slow: float = 0.7
@export var mark_color: Color = Color(0.2, 0.15, 0.25, 1)
## 먹 독 (메인 12-08 방안): 0보다 크면 먹 자국이 0.25초마다 이만큼 피해 (자국 시간 mark_by_stage 동안, 성장·칸 피해 배율 받음).
## 0이면 느림만 (지금).
@export var mark_damage: int = 0
@export_group("모으며 조준 (끌면)")
## 모으는 동안 끌면 화폭 가운데를 그 방향으로 이만큼(px) 옮긴다 (끌지 않으면 영웅 자리).
@export var steer_offset: float = 200.0
## 조준 원에 더하는 적 몸(px): 화폭은 반경 + 적 몸 안의 적을 가둔다 (SkillContext.enemies_in_radius).
@export var aim_edge_px: float = 20.0
## 피해 배율.
@export var damage_mult: float = 1.0
## 크기가 31과 달라진 만큼 한 번의 피해를 맞추는 몫 (넓게 0~4장, 비면 1): 장 수마다 31과 ±5% (메인 12-26).
@export var wide_fill: PackedFloat32Array = PackedFloat32Array()
@export_group("큰 변형 · 긴 가둠 (패 v4)")
## 0보다 크면 먹 테와 굳은 모습이 풀릴 때까지 남고 (CanvasHold), 마지막 타가 밖으로 튕기지 않아 적이 안에 남는다.
@export var hold_rim: int = 0
## 두루마리의 폭은 맞는 원의 지름 그대로, 화면을 덮지 않게 이만큼(px)까지 (넓게 2장부터 이 폭).
@export var art_max: float = 640.0
@export_group("완성 (변형의 바탕): 새 그림 없이 같은 화폭의 조임이 세진다")
## 완성이 화폭의 타에 더하는 몫 (화폭 피해의 몫). 변형을 고르면 그 변형의 타가 대신한다.
@export var finish_ratio: float = 0.0
@export_group("변형 (32, CanvasForms)")
## 풀리는 화폭: 닫힌 화폭의 먹이 풀리며 바깥까지 휩쓰는 피해 (화폭 피해의 몫). 조이는 화폭: 가장 센 적을 감아 조이는 피해 모두. 둘 다 0이면 완성 그대로.
@export var unroll_ratio: float = 0.0
@export var clamp_ratio: float = 0.0
@export var form_gap: float = 0.1  ## 마지막 조임 뒤 변형이 시작하기까지 (초)
@export_group("")
## 패 없을 때의 가장 큰 반경 (wide_k).
@export var radius_base: float = 320.0


## 모은 만큼 화폭 반경·가두는 시간 (charge_scaling이 있으면 그 마디대로 계단, 다 모으면 max).
func radius_for(charge: float) -> float:
	return _between(min_radius, max_radius, charge)


func hold_for(charge: float) -> float:
	return _between(min_hold, max_hold, charge)


func _between(lo: float, hi: float, charge: float) -> float:
	return charge_scaling.between(lo, hi, charge) if charge_scaling else lerpf(lo, hi, clampf(charge, 0.0, 1.0))


## 0장보다 몇 배 넓은가 (그림의 화면 상한도 그만큼): 장마다의 크기 배율(growth_size)까지 든 반경으로 잰다.
func wide_k() -> float:
	return maxf(max_radius / maxf(radius_base * (growth_size[0] if not growth_size.is_empty() else 1.0), 1.0), 1.0)


func cast(ctx: SkillContext, charge: float) -> SkillRun:
	var c := clampf(charge, 0.0, 1.0)
	var center := center_of(ctx)
	_with_flair(0, func() -> void: ChargeRelease.play(ctx, self, c, center, ctx.player.facing, -1.0, -1, radius_for(c) * FLASH_OUT))  # 모은 만큼 흔들림, 다 모았으면 번쩍임 (장이 늘어도 0장만큼만)
	if CanvasForms.on(self):  # 고른 변형은 화폭이 닫힌 뒤에 이어진다
		CanvasForms.after(self, ctx, center, radius_for(c))
	return open(ctx, c, center)


## 펼칠 가운데: 영웅 자리, 끌어서 조준했으면 그쪽으로 steer_offset.
func center_of(ctx: SkillContext) -> Vector2:
	return ctx.player.global_position + (aim(ctx) * steer_offset if charge_aim and ctx.aim_steered else Vector2.ZERO)


## 펼치고부터 화폭의 먹이 다 끝나는 초: 마지막 조임, 변형이 있으면 그 끝까지.
func done_at() -> float:
	if clamp_ratio > 0.0:
		return delay + form_gap + CanvasForms.BEATS[-1]
	return delay + form_gap + CanvasForms.SPREAD if unroll_ratio > 0.0 else delay


## 다 모은 한 번의 피해 (변형도 여기서 몫을 뗀다).
func power() -> float:
	return damage * damage_mult * (wide_fill[mini(wide_cards(), wide_fill.size() - 1)] if not wide_fill.is_empty() else 1.0)


## 화폭의 타가 한 적에게 주는 피해 모두 (완성의 덤까지).
func total() -> int:
	return roundi(power() * (1.0 + (0.0 if CanvasForms.on(self) else finish_ratio)))


## 넓게를 고른 장 수 (두 줄 셈일 때만).
func wide_cards() -> int:
	return SkillRows.wide_of(vfx_level) if SkillRows.packed(vfx_level) else 0


## center에 화폭 하나를 펼친다 (가두고 조인다).
func open(ctx: SkillContext, c: float, center: Vector2) -> TrapRun:
	var r := radius_for(c)
	ctx.foretell(center)  # 펼쳐질 화폭으로 먹 기운이 모인다
	var trapped: Array[Enemy] = []
	for en in ctx.enemies_in_radius(center, r):
		if en.health.is_alive():
			en.stun(hold_for(c))
			trapped.append(en)
	_with_flair(1, func() -> void: ctx.impact(center, Vector2.ZERO, minf(r, art_max * 0.5), -1.0, center, r))  # 무대 장치(화약통)는 맞는 반경 그대로. 두루마리가 가두는 동안 가운데부터 양옆으로 펼쳐진다 (판정 크기)
	if ctx.fx and range_rings:
		ctx.fx.add_ring(center, r, delay + RING_OVER, fx_color)
		for k in 1 + int(_stage_val(rim_by_stage, c, 0.0)):
			ctx.fx.add_ring(center, r * (0.97 - 0.045 * k), delay + RING_OVER, Color(Ink.INK, 0.6))
	if hold_rim > 0:
		CanvasHold.start(ctx, center, r, trapped, hold_for(c), fx_color)
	var n := hits_for(c)
	var squeezed := n > 1 and not trapped.is_empty()
	if squeezed:
		_squeeze(ctx, trapped, center, r, n, charge_scaling != null and charge_scaling.is_full(c))
	var run := TrapRun.new(self, ctx, trapped, center, r)
	run.squeezed = squeezed
	run.mark_time = _stage_val(mark_by_stage, c, 0.0)
	return run


## 그리는 동안만 화려함을 top까지로 (32, 사용자 12-27 "화폭은 보이지도 않네"): 완성의 화려함(3·4)은 먹 얼룩과 메뚜기 획을, 한 줄을 다 채운 화려함(2)은 마지막 타의 짙은 먹 고리를 화면 가득 덮는다. 크기와 타 수는 그대로.
func _with_flair(top: int, draw: Callable) -> void:
	var was := vfx_level
	if SkillRows.packed(was):
		vfx_level = SkillRows.pack(mini(SkillRows.flair_of(was), top), SkillRows.wide_of(was), SkillRows.many_of(was))
	draw.call()
	vfx_level = was


## 이번 모으기의 조이는 박자 수.
func hits_for(c: float) -> int:
	var extra := maxi(squeeze_hits - squeeze_hits_base, 0) if squeeze_hits_base > 0 and not hits_by_stage.is_empty() else 0
	return maxi(roundi(_stage_val(_ints(hits_by_stage), c, float(squeeze_hits))) + extra, 1)


func _ints(a: PackedInt32Array) -> PackedFloat32Array:
	var f := PackedFloat32Array()
	for v in a:
		f.append(float(v))
	return f


## 모으기 마디 값 (표가 비거나 마디 정보가 없으면 dflt).
func _stage_val(table: PackedFloat32Array, c: float, dflt: float) -> float:
	return ChargeScaling.pick(table, charge_scaling, c, dflt)


## 첫 간격: squeeze_start부터 delay까지 n-1칸이 squeeze_accel배씩 줄어들게.
func squeeze_gap(hits: int = -1) -> float:
	var n := maxi(hits if hits > 0 else squeeze_hits, 2)
	var a := clampf(squeeze_accel, 0.1, 1.0)
	var span := maxf(delay - squeeze_start, 0.05)
	return span / float(n - 1) if is_equal_approx(a, 1.0) else span * (1.0 - a) / (1.0 - pow(a, n - 1))


func _squeeze(ctx: SkillContext, trapped: Array[Enemy], center: Vector2, r: float, n: int, full := false) -> void:
	var rake := WaveRake.standalone(ctx, center, squeeze_gap(n))
	rake.accel = squeeze_accel
	rake.sfx = &"mat_ink"
	var beats := beat_vfx != null or final_vfx != null
	rake.heavy_ticks = beats  # 박자마다 묵직한 한 타 충격 (톡톡 대신)
	rake.finale = not beats  # 마무리 멈춤은 마지막 박자가 직접 (두 번 멈추지 않게)
	for en in trapped:
		var pl := WaveRake.plan(total(), n, squeeze_last_weight, final_push if hold_rim <= 0 else 0.0, 0.0)  # 밀침은 마지막 타에만
		var out := en.global_position - center
		rake.schedule(en, squeeze_start, pl[0], pl[1], out.normalized() if out.length_squared() > 1.0 else Vector2.RIGHT)
	if beats:
		var t := squeeze_start
		var gap := squeeze_gap(n)
		for k in n:
			var last := k == n - 1
			rake.schedule_fx(t, _beat.bind(ctx, center, r, last))
			t += gap
			gap *= squeeze_accel
		if full and final_again > 0.0 and final_vfx and not CanvasForms.on(self):  # 다 모음: 마지막 먹이 한 번 더 터진다 (변형은 제 마무리가 잇는다)
			rake.schedule_fx(delay + final_again, func() -> void: _with_flair(1, func() -> void: _burst(final_vfx, center, r)))


func _burst(v: SkillVfxData, center: Vector2, r: float) -> void:
	FxCoverage.cap_k = wide_k()
	Feedback.vfx_burst(v, center, Vector2.ZERO, vfx_level, r)
	FxCoverage.cap_k = 1.0


## 한 박자 (화폭 하나에 한 번): 먹 맥박·멈춤·흔들림, 마지막은 터짐·큰 멈춤·국악.
func _beat(ctx: SkillContext, center: Vector2, r: float, last: bool) -> void:
	FxCoverage.cap_k = wide_k()
	if last or not SkillRows.packed(vfx_level):  # 패를 고르면 박자마다 커지고 잦아지는 물결 고리가 희게 이어져 두루마리를 덮는다
		_with_flair(1, func() -> void: Feedback.vfx_burst(final_vfx if last else beat_vfx, center, Vector2.ZERO, vfx_level, r))
	elif ctx.fx:
		ctx.fx.pinch_rings(center, delay + RING_OVER)  # 대신 끝을 두른 먹 고리가 조임마다 안으로 조인다 (12-28)
	FxCoverage.cap_k = 1.0
	ctx.hit_stop(final_stop if last else beat_stop)
	ctx.shake(final_shake if last else beat_shake)
	if last and Feedback.instance:
		for k in final_sfx:
			Feedback.instance.play(k, 0.05)


class TrapRun extends SkillRun:
	var skill: CanvasSkill
	var ctx: SkillContext
	var trapped: Array[Enemy]
	var center: Vector2
	var r: float
	var left: float
	## 조이는 타가 피해를 넣었다 (끝에는 연출만).
	var squeezed: bool = false
	## 끝난 자리에 남길 먹 자국 시간 (0이면 없음).
	var mark_time: float = 0.0
	var _gen := 0  # 펼친 구역의 번호: 넘어간 뒤 끝나면 새 구역에 먹 자국을 남기지 않는다

	func _init(p_skill: CanvasSkill, p_ctx: SkillContext, p_trapped: Array[Enemy], p_center: Vector2, p_r: float) -> void:
		skill = p_skill
		ctx = p_ctx
		trapped = p_trapped
		center = p_center
		r = p_r
		left = p_skill.delay
		_gen = CastLife.zone_of(ctx)

	func tick(delta: float) -> bool:
		left -= delta
		if left <= 0.0 and not finished:
			for en in trapped:
				if squeezed:
					hits += 1
				elif is_instance_valid(en) and ctx.hit(en, skill.total()):
					hits += 1
			Feedback.impact_haptic()  # 그림은 펼칠 때 이미 나왔다 (다시 펼치지 않음)
			_mark()
			if squeezed and skill.final_vfx:  # 마지막 박자가 이미 터짐·멈춤·흔들림을 냈다
				finished = true
				return finished
			if ctx.fx and skill.range_rings:
				ctx.fx.add_ring(center, r, 0.3, Color(1, 1, 1))
			ctx.shake(0.25)
			finished = true
		return finished


	## 먹 자국: 화폭 자리에 느림만 남는 웅덩이 (피해 0, DamageZone).
	func _mark() -> void:
		if CastLife.over(ctx, _gen) or mark_time <= 0.0 or (skill.mark_slow >= 1.0 and skill.mark_damage <= 0):
			return
		var z := DamageZone.new()
		z.ctx = ctx
		z.radius = r
		z.duration = mark_time
		z.interval = 0.25
		z.damage = skill.mark_damage  # 먹 독 (0 = 느림만)
		z.quiet_end = true  # 독 틱은 끝 멈춤 없이 (늦게 끝나는 4 피해에 멈춤·진동 X)
		z.slow_factor = skill.mark_slow
		z.art_share = 1.0 / pow(skill.wide_k(), 2.0)  # 넓을수록 같은 먹이 옅게 퍼진다 (화면을 덮지 않게, 판정은 그대로)
		z.art_dry = MARK_DRY if skill.wide_cards() > 0 else 1.0
		z.color = skill.mark_color
		ctx.add_to_world(z, center)


## 조준 표시: 끈 방향 steer_offset 자리에 지금 충전의 화폭 반경 원.
func draw_aim(canvas: CanvasItem, c: float, dir: Vector2, d: ChargeMarkerData, _power: float = 1.0) -> bool:
	ChargeAim.draw_circle_aim(canvas, dir * steer_offset, radius_for(c) + aim_edge_px, c, d)
	return true
