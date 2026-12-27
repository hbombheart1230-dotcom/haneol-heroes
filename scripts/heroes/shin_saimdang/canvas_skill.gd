class_name CanvasSkill
extends SkillDef
## 사임당 · 화폭 펼치기(가칭): 충전한 만큼 큰 화폭을 펼쳐 안의 적을 그림 속에 가두고(기절), 잠시 뒤 피해.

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
@export_group("큰 변형 · 겹화폭 (패 v4)")
## 0보다 크면 큰 화폭 밖에 따로 모인 무리에 작은 화폭 (크기·시간·피해 twin_k배) 하나 더, twin_gap초 뒤.
## 따로 모인 무리가 없으면 그리지 않고, 그 피해는 큰 화폭의 타에 합친다 (32: 큰 고리 안의 작은 고리가 대장 예고를 둘로 보이게 했다).
@export var twin: int = 0
@export var twin_k: float = 0.6
@export var twin_gap: float = 0.35
## 작은 화폭이 다른 무리로 갔을 때 큰 화폭 안의 큰 적(정예부터)만 더 받는 몫 (화폭 피해의 몫, 넓게 장 수마다): 안쪽 · 감기는 가장자리.
## 완성이 낮춘 몫을 앞 장만큼만 메운다. 졸병은 그대로 (떼가 이미 31의 1.34배, 메인 12-27).
@export var twin_big_in: PackedFloat32Array = PackedFloat32Array()
@export var twin_big_rim: PackedFloat32Array = PackedFloat32Array()
@export var twin_crowd: int = 3    ## 이만큼 모여야 무리다 (대장·중장은 혼자여도)
@export var twin_apart: float = 0.35  ## 작은 화폭의 가운데는 큰 화폭 끝에서 제 반경의 이만큼 밖
@export_group("변형 (32, CanvasForms)")
## 풀리는 화폭: 감긴 먹이 풀리며 바깥까지 휩쓰는 피해 (화폭 피해의 몫). 조이는 화폭: 가장 센 적을 감아 조이는 피해 모두. 둘 다 0이면 완성 그대로.
@export var unroll_ratio: float = 0.0
@export var clamp_ratio: float = 0.0
@export_group("넓게 · 먹이 안으로 감긴다 (CanvasSwirl, 32)")
## 넓게 1·2·3·4장에서 먹이 닿는 끝 (반경의 몫). 비면 안 감긴다.
@export var curl_land: PackedFloat32Array = PackedFloat32Array([0.89, 0.77, 0.65, 0.56])
@export var curl_share: float = 1.2   ## 쓸린 적이 한 번 더 받는 피해 (화폭 피해의 몫: 화폭은 남는 먹의 독이 더 커서 이만해야 한 장에 6~15%)
@export var curl_boss: float = 0.4    ## 대장·중장이 받는 몫 (끌리지 않고 스치기만)
@export var curl_clear: float = 130.0 ## 영웅 둘레 이만큼(px) 안으로는 끌지 않는다
@export var curl_stun: float = 0.7    ## 쓸린 뒤 비틀거리는 초
@export var curl_secs: float = 0.34
@export var curl_turn: float = 0.4    ## 끌려오며 비껴 도는 각 (라디안, 적마다 0.3~1배)
@export var curl_turn_at: float = 0.3 ## 이만큼(반경의 몫) 안으로 끌릴 때 다 돈다, 덜 끌리면 덜
@export var curl_width: float = 0.66   ## 먹 가닥의 폭 (반경의 몫)
@export var curl_tint: Color = Color(0.7, 0.6, 0.85)  ## 가운데 먹 소용돌이만큼 짙게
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


const SCREEN_HALF_W := 330.0  ## 세로 폰 화면의 반 너비 (세계 px)


## 0장보다 몇 배 넓은가 (그림의 화면 상한도 그만큼): 장마다의 크기 배율(growth_size)까지 든 반경으로 잰다.
func wide_k() -> float:
	return maxf(max_radius / maxf(radius_base * (growth_size[0] if not growth_size.is_empty() else 1.0), 1.0), 1.0)


func cast(ctx: SkillContext, charge: float) -> SkillRun:
	var c := clampf(charge, 0.0, 1.0)
	var center := center_of(ctx)
	ChargeRelease.play(ctx, self, c, center, ctx.player.facing)  # 모은 만큼 흔들림, 다 모았으면 번쩍임
	if SkillRows.packed(vfx_level):
		CanvasSwirl.start(ctx, self, center, radius_for(c), wide_cards())
	if CanvasForms.on(self):  # 고른 변형이 완성의 작은 화폭을 대신한다
		CanvasForms.after(self, ctx, center, radius_for(c))
	elif twin > 0:
		var spot := twin_spot(ctx, center, radius_for(c), radius_for(c) * twin_k)
		if spot.is_finite():
			_twin_after(ctx, c, center, spot)
			return open(ctx, c, center, 0.0, spot)
		else:
			return open(ctx, c, center, twin_k)
	return open(ctx, c, center)


## 펼칠 가운데: 영웅 자리, 끌어서 조준했으면 그쪽으로 steer_offset.
func center_of(ctx: SkillContext) -> Vector2:
	return ctx.player.global_position + (aim(ctx) * steer_offset if charge_aim and ctx.aim_steered else Vector2.ZERO)


const TWIN_LATE := 0.05  ## 작은 화폭은 물리 틱을 두 번 건너 열려 마지막 타가 조금 늦다


## 펼치고부터 화폭의 먹이 다 끝나는 초: 마지막 조임, 감김(넓게), 작은 화폭(twin)이나 변형까지.
func done_at() -> float:
	var curled := delay + (curl_secs if CanvasSwirl.land_of(self, wide_cards()) < 1.0 else 0.0)
	if clamp_ratio > 0.0:
		return maxf(curled, delay + curl_secs * 0.8 + CanvasForms.BEATS[-1])
	if unroll_ratio > 0.0:
		return delay + curl_secs + CanvasForms.SPREAD
	return maxf(curled, twin_gap + delay + TWIN_LATE if twin > 0 else 0.0)


## 다 모은 한 번의 피해 (작은 화폭·감김·변형도 여기서 몫을 뗀다).
func power() -> float:
	return damage * damage_mult * (wide_fill[mini(wide_cards(), wide_fill.size() - 1)] if not wide_fill.is_empty() else 1.0)


## 작은 화폭이 다른 무리로 갔을 때 큰 적의 덤 (twin_big_*).
func big_fill(rim: bool) -> float:
	var t := twin_big_rim if rim else twin_big_in
	return t[mini(wide_cards(), t.size() - 1)] if not t.is_empty() else 0.0


## 넓게를 고른 장 수 (두 줄 셈일 때만).
func wide_cards() -> int:
	return SkillRows.wide_of(vfx_level) if SkillRows.packed(vfx_level) else 0


## center에 화폭 하나를 펼친다 (가두고 조인다). core > 0: 안의 적 모두 펼치지 않은 작은 화폭의 피해(core배)까지 받는다 (가운데만 주면 가장자리는 완성의 감산만 남아 3장보다 약했다, 12-27).
## away: 다른 무리로 간 작은 화폭의 자리 (큰 적만 twin_big_* 만큼 더, 그 작은 화폭도 맞을 적은 덤 없이).
func open(ctx: SkillContext, c: float, center: Vector2, core: float = 0.0, away: Vector2 = Vector2.INF) -> TrapRun:
	var r := radius_for(c)
	ctx.foretell(center)  # 펼쳐질 화폭으로 먹 기운이 모인다
	var trapped: Array[Enemy] = []
	for en in ctx.enemies_in_radius(center, r):
		if en.health.is_alive() and (not only_seen() or StrongestFoe.seen(en)):  # 화면 밖의 적은 안 가둔다
			en.stun(hold_for(c))
			trapped.append(en)
	ctx.impact(center, Vector2.ZERO, r)  # 두루마리가 가두는 동안 가운데부터 양옆으로 펼쳐진다 (판정 크기)
	if ctx.fx and range_rings:
		ctx.fx.add_ring(center, r, delay + 0.3, fx_color)
		ctx.fx.add_ring(center, r * 0.97, delay + 0.3, Color(Ink.INK, 0.6))
	if hold_rim > 0:
		CanvasHold.start(ctx, center, r, trapped, hold_for(c), fx_color)
	var n := hits_for(c)
	var squeezed := n > 1 and not trapped.is_empty()
	if squeezed:
		_squeeze(ctx, trapped, center, r, n, core, away)
	var run := TrapRun.new(self, ctx, trapped, center, r)
	run.squeezed = squeezed
	run.mark_time = _stage_val(mark_by_stage, c, 0.0)
	return run


## 겹화폭: twin_gap초 뒤 옆 무리에 작은 화폭 하나 더 (모두 twin_k배 — 크기·시간·피해). 멈칫은 큰 화폭에만.
## spot은 펼칠 때 정한 자리 그대로: 다시 고르면 큰 적의 덤 (open의 away)과 맞는 적이 어긋난다.
func _twin_after(ctx: SkillContext, c: float, center: Vector2, spot: Vector2) -> void:
	var gen := CastLife.zone_of(ctx)
	TickDelay.after(ctx.player, twin_gap, func() -> void:
		if CastLife.over(ctx, gen):
			return
		var t := small_one(c)
		if spot.distance_to(center) < radius_for(c) + t.max_radius and CanvasSwirl.land_of(self, wide_cards()) < 1.0:
			t.final_push = 0.0  # 겹치면 막 쓸려 온 적을 도로 밀지 않는다
		var run := t.open(ctx, c, spot)
		TickDelay.after(ctx.player, delay, func() -> void:
			if not CastLife.over(ctx, gen):
				run.tick(delay + 1.0)))


## 작은 화폭 (사본).
func small_one(c: float) -> CanvasSkill:
	var t := duplicate() as CanvasSkill
	t.twin = 0
	t.curl_land = PackedFloat32Array()  # 감기는 것은 큰 화폭만
	t.max_radius = radius_for(c) * twin_k
	t.min_radius = t.max_radius
	t.max_hold = hold_for(c) * twin_k
	t.min_hold = t.max_hold
	t.damage = maxi(roundi(damage * twin_k), 1)
	t.beat_stop = 0.0
	t.beat_vfx = null  # 흰 터짐은 큰 화폭에만 (29만큼)
	t.final_stop = 0.0
	t.beat_shake *= 0.5
	t.final_shake *= 0.5
	t.mark_by_stage = PackedFloat32Array()
	return t


## 작은 화폭 자리: 큰 화폭 밖에서 적이 가장 많이 모인 무리의 가운데 (맞닿는 거리까지, 화면 끝 안). 따로 모인 무리가 없으면 Vector2.INF.
func twin_spot(ctx: SkillContext, center: Vector2, r: float, small: float) -> Vector2:
	var out: Array[Enemy] = []
	for en in ctx.enemies_in_radius(center, r + small):
		if en.health.is_alive() and en.global_position.distance_to(center) > r and absf(en.global_position.x - ctx.player.global_position.x) <= SCREEN_HALF_W and StrongestFoe.seen(en):
			out.append(en)
	var best := Vector2.INF
	var most := 0
	for en in out:
		var crowd := out.filter(func(o: Enemy) -> bool: return o.global_position.distance_to(en.global_position) <= small * 0.8)
		if crowd.size() <= most or (crowd.size() < twin_crowd and not crowd.any(func(o: Enemy) -> bool: return StrongestFoe.rank(o) >= 2)):
			continue
		most = crowd.size()
		best = Vector2.ZERO
		for o: Enemy in crowd:
			best += o.global_position / float(most)  # 무리의 가운데
	if best.is_finite():  # 큰 고리와 겹쳐 보이지 않게 밖으로
		best = center + (best - center).normalized() * maxf(best.distance_to(center), r + small * twin_apart)
	return best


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
	if table.is_empty() or charge_scaling == null:
		return dflt
	return table[clampi(charge_scaling.stage_of(c), 0, table.size() - 1)]


## 첫 간격: squeeze_start부터 delay까지 n-1칸이 squeeze_accel배씩 줄어들게.
func squeeze_gap(hits: int = -1) -> float:
	var n := maxi(hits if hits > 0 else squeeze_hits, 2)
	var a := clampf(squeeze_accel, 0.1, 1.0)
	var span := maxf(delay - squeeze_start, 0.05)
	return span / float(n - 1) if is_equal_approx(a, 1.0) else span * (1.0 - a) / (1.0 - pow(a, n - 1))


func _squeeze(ctx: SkillContext, trapped: Array[Enemy], center: Vector2, r: float, n: int, core: float = 0.0, away: Vector2 = Vector2.INF) -> void:
	var rake := WaveRake.standalone(ctx, center, squeeze_gap(n))
	rake.accel = squeeze_accel
	rake.sfx = &"mat_ink"
	var beats := beat_vfx != null or final_vfx != null
	rake.heavy_ticks = beats  # 박자마다 묵직한 한 타 충격 (톡톡 대신)
	rake.finale = not beats  # 마무리 멈춤은 마지막 박자가 직접 (두 번 멈추지 않게)
	var dmg := roundi(power())
	var land := CanvasSwirl.land_of(self, wide_cards())
	var twice: Array[Enemy] = []  # 작은 화폭도 맞을 적
	if away.is_finite():
		twice = ctx.enemies_in_radius(away, r * twin_k)
	for en in trapped:
		var out := en.global_position - center
		var pushed := hold_rim <= 0 and not (CanvasSwirl.under(out, r, land) and CanvasSwirl.draggable(en))  # 곧 안으로 쓸릴 적은 밖으로 밀지 않는다
		var more := core
		if away.is_finite() and StrongestFoe.rank(en) > 0 and en not in twice:
			more = big_fill(CanvasSwirl.under(out, r, land))
		var pl := WaveRake.plan(dmg + roundi(dmg * more), n, squeeze_last_weight, final_push if pushed else 0.0, 0.0)  # 밀침은 마지막 타에만
		rake.schedule(en, squeeze_start, pl[0], pl[1], out.normalized() if out.length_squared() > 1.0 else Vector2.RIGHT)
	if beats:
		var t := squeeze_start
		var gap := squeeze_gap(n)
		for k in n:
			var last := k == n - 1
			rake.schedule_fx(t, _beat.bind(ctx, center, r, last))
			t += gap
			gap *= squeeze_accel


## 완성의 터짐은 남보라 먹으로만: 그어지는 동안 밝은 결이 희게 뜨고 하늘빛이 더해지던 것을 뺀 사본 (메인 12-26). 완성 아래는 그대로.
func _ink_only(v: SkillVfxData) -> SkillVfxData:
	if v == null or v.ramp == null or SkillRows.flair_of(vfx_level) <= 2 or not SkillRows.packed(vfx_level):
		return v
	if not _inked.has(v):
		var g := v.duplicate() as SkillVfxData
		g.ramp = v.ramp.duplicate() as VfxRamp
		g.ramp.shape_glow = 0.0
		g.dim = 0.42
		_inked[v] = g
	if StrokeReveal.hero_of(v) != "":
		StrokeReveal.adopt(_inked[v], StrokeReveal.hero_of(v))
	return _inked[v]


static var _inked := {}


## 한 박자 (화폭 하나에 한 번): 먹 맥박·멈춤·흔들림, 마지막은 터짐·큰 멈춤·국악.
func _beat(ctx: SkillContext, center: Vector2, r: float, last: bool) -> void:
	FxCoverage.cap_k = wide_k()
	Feedback.vfx_burst(_ink_only(final_vfx if last else beat_vfx), center, Vector2.ZERO, SkillRows.calm(vfx_level), r)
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
				elif is_instance_valid(en) and ctx.hit(en, roundi(skill.power())):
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
		z.color = skill.mark_color
		ctx.add_to_world(z, center)


## 조준 표시: 끈 방향 steer_offset 자리에 지금 충전의 화폭 반경 원.
func draw_aim(canvas: CanvasItem, c: float, dir: Vector2, d: ChargeMarkerData, _power: float = 1.0) -> bool:
	ChargeAim.draw_circle_aim(canvas, dir * steer_offset, radius_for(c) + aim_edge_px, c, d)
	return true
