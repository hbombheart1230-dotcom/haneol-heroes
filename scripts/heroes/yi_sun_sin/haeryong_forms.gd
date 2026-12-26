class_name HaeryongForms
extends RefCounted
## 순신 해룡참 변형 둘 (32, 메인 12-26): 둘 다 '휘감기 한 번 + 큰 것 한 번'. 있는 용 그림·물마루 붓만 쓴다.
## 무는 용 (bite_reach > 0): 휘감은 뒤 숨 BITE_BREATH초, 그 안 가장 센 적에게 용 한 마리가 곧장 뻗어 BITE_FLY초에 문다. 머리가 1.3배로 커지며
##  크게 한 번 맞고 물보라 한 번, 몸은 꼬리부터 풀린다. 닿기 BITE_LOCK초 전에 자리를 못박아 비킨 적은 빗나간다. 센 적이 없으면 가장 가까운 적.
## 부서지는 용 (shatter_k > 0): 휘감는 끝에서 물마루가 앞 부채(SHATTER_DEG도) 가득 한 번 터져 나가 (닿는 끝 = 완성의 shatter_k배) 졸병을 바깥으로 민다.

const BITE_BREATH := 0.08
const BITE_FLY := 0.15
const BITE_HEAD_K := 1.3
const BITE_ARC_DEG := 0.0  ## 길이 곧음: 끝 근처에서 길이 완만해 호가 조금이라도 있으면 머리가 옆(호 방향)으로 눕는다 (InkDragonFx.point 접선)
const BITE_STAY := 0.05
const BITE_PULL := 0.06  ## 뒤로 당긴 자리에서 튀어 나오는 시간 (당김 PULL_PX)
const PULL_PX := 20.0
const BITE_LUNGE := 0.06  ## 마지막에 발 앞에서 허리께로 쑥 무는 시간 (덮는 0.1초 안)
const SCATTER_TIME := 0.2
const BITE_T0 := 0.04  ## 처음부터 보이게 한 나이
const SHATTER_DEG := 200.0
const SHATTER_TIME := 0.2
const SHATTER_FADE := 0.1
const LUMPS := 4
const BITE_SIZE := 1.3  ## 무는 용의 굵기 (넓게 장 수와 상관없이 31 그대로)


static func after(s: HaeryongSkill, ctx: SkillContext, center: Vector2, dir: Vector2) -> void:
	if ctx == null or not is_instance_valid(ctx.player):
		return
	var wrap := YiFinisherFrame.get_default().hit_window
	if s.bite_reach > 0.0:
		TickDelay.after(ctx.player, wrap, func() -> void:  # 휘감은 용이 옅어지는 동안 새 용이 어깨 옆에서 머리를 쳐든다
			_bite(s, ctx, _scatter(ctx)))
	if s.shatter_k > 0.0:
		var at := YiBraidData.get_default().bite_all if completed(s) and s.beats > 1 else wrap
		TickDelay.after(ctx.player, at, func() -> void: _shatter(s, ctx, center, dir))


## 두 줄을 다 채운 완성 (변형 '부서지는 용'을 고르면 물마루 몫이 커져 여기 안 든다): 물마루 덩이 대신 용들이 함께 문다.
static func completed(s: HaeryongSkill) -> bool:
	return s.shatter_k > 0.0 and s.shatter_ratio < 1.0


## 휘감은 용을 꼬리부터 걷는다 (새 용이 머리 끝에서 이어 솟는 동안 천천히 옅어짐). 반환: 그 용 머리의 끝 자리 (없으면 zero).
static func _scatter(ctx: SkillContext) -> Vector2:
	var head := Vector2.ZERO
	if ctx == null or not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree():
		return head
	for n in ctx.player.get_tree().get_nodes_in_group(InkDragonFx.GROUP):
		var d := n as InkDragonFx
		if d == null or not is_instance_valid(d):
			continue
		d.remove_from_group(InkDragonFx.GROUP)
		head = d.global_position + d.point(1.0)
		var tw := d.create_tween()
		tw.tween_property(d, "modulate:a", 0.0, SCATTER_TIME)
		tw.tween_callback(d.queue_free)
	return head


## 무는 용의 용 자료: 길이 끝까지 곧게 솟고(rise 1) 끝에서 더 안 눕는다 (머리 방향 = 길의 방향, 끝 뒤도 바깥으로 조금).
static func bite_data() -> InkDragonData:
	var d := YiFinisherFrame.get_default().clean_dragon.live().duplicate() as InkDragonData
	d.fresh_look = null
	d.sweep_time = BITE_FLY
	d.body_len = 0.35
	d.rise = 1.0
	d.rise_from = 0.35
	d.coil_k = 1.05
	d.coil_turn = 0.0
	d.size_by_stage = PackedFloat32Array([BITE_SIZE])
	d.wobble_px = 0.0
	return d


## 머리 그림이 서 있는 쪽: 왼쪽을 볼 때 위아래를 뒤집어 거꾸로 서지 않게.
static func side_of(dir: Vector2) -> float:
	return -1.0 if dir.x < 0.0 else 1.0


## 무는 순간의 틀 (순수, 시험용): 용이 과녁 쪽으로 겨눈 방향·닿는 끝(reach)·머리 길이(목 → 이빨). 이빨이 과녁 몸 안쪽 40%에 닿는다.
static func bite_plan(d: InkDragonData, level: int, from: Vector2, target: Vector2, body_r: float) -> Dictionary:
	var dist := from.distance_to(target)
	var head_len := d.head_size.x * GrowthStep.k(d.size_by_stage, level) * BITE_HEAD_K * (1.0 - d.head_neck)
	var neck := maxf(dist - body_r * 0.4 - head_len, 50.0)
	return {"reach": neck / maxf(d.radius_k, 0.1), "neck": neck, "head_len": head_len}


static func pick(ctx: SkillContext, center: Vector2, reach: float) -> Enemy:
	var best: Enemy = null
	var best_rank := -1.0
	var best_d := 0.0
	for en in ctx.enemies_in_radius(center, reach):
		if en.health == null:
			continue
		var rank := float(en.health.max) + (1.0e12 if en.data != null and en.data.is_boss else 0.0)
		var d := en.global_position.distance_to(center)
		if best == null or rank > best_rank or (is_equal_approx(rank, best_rank) and d < best_d):
			best = en
			best_rank = rank
			best_d = d
	return best


static func _bite(s: HaeryongSkill, ctx: SkillContext, head_end: Vector2) -> void:
	if ctx.stopped or not is_instance_valid(ctx.player) or ctx.player.is_dead():
		return
	var center := ctx.player.global_position
	var en := pick(ctx, center, s.bite_reach)
	if en == null:
		return
	var at := en.global_position  # 쳐든 순간 자리를 못박는다
	var who := en.get_instance_id()
	var origin := center  # 영웅 곁에서 대장 발 앞까지 곧게 (감던 용은 겹쳐 옅어진다 — 빈 틈 없이)
	var waist := Vector2(0.0, -en.body_radius * en.size_mult * 0.5)  # 마지막 0.1초에 발 앞에서 허리께로 쑥 문다
	var aim := at
	var to := aim - origin
	var dist := to.length()
	var dir := to / maxf(dist, 1.0)
	var d := bite_data()
	var plan := bite_plan(d, s.vfx_level, origin, aim, en.body_radius * en.size_mult)
	var fx := InkDragonFx.spawn(ctx, d, origin, dir, plan["reach"], BITE_ARC_DEG, s.vfx_level)
	var lunge_at := BITE_BREATH + BITE_FLY - BITE_T0 - BITE_LUNGE
	if fx:
		fx.remove_from_group(InkDragonFx.GROUP)
		fx.side = side_of(dir)
		fx.swell_in = BITE_FLY
		fx.swell_to = BITE_HEAD_K
		fx.linger = BITE_STAY  # 이빨이 닿은 채 머물다 흩어진다
		fx._t = 0.04  # 처음부터 보임
		fx.set_process(false)  # 숨 동안 머리를 쳐든 채 선다
		fx.global_position = center - dir * PULL_PX
		fx.queue_redraw()
		TickDelay.after(ctx.player, BITE_BREATH, func() -> void:
			if not is_instance_valid(fx):
				return
			fx.set_process(true)  # 머리부터 온전히 보이며 날아간다 (몸이 따라오고 뒤쪽부터 풀림)
			fx.create_tween().tween_property(fx, "global_position", center, BITE_PULL).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD))
		TickDelay.after(ctx.player, lunge_at, func() -> void:
			if is_instance_valid(fx):
				fx.create_tween().tween_property(fx, "global_position", center + waist, BITE_LUNGE).set_ease(Tween.EASE_IN))
		TickDelay.after(ctx.player, BITE_BREATH + BITE_FLY - BITE_T0 - 0.1, func() -> void:
			if is_instance_valid(fx):
				fx.z_index = 12)  # 닿는 0.1초만 대장 앞 층
	TickDelay.after(ctx.player, BITE_BREATH + BITE_FLY - BITE_T0, func() -> void:  # 이빨이 닿는 틀
		if ctx.stopped or not is_instance_valid(ctx.player):
			return
		var t := instance_from_id(who) as Enemy
		if t == null or not is_instance_valid(t) or t.global_position.distance_to(at) > 70.0:
			return  # 비켜섰다
		ComboSteps.push_out(t, center, 0.0, s.knockback * 0.3)
		ctx.hit(t, maxi(roundi(s.damage * s.bite_ratio), 1), true)
		Feedback.shake(6.0)
		if s.fan != null:
			var foot := t.global_position + waist  # 무는 자리 (허리께)
			Feedback.vfx_burst(s.fan.burst_vfx, foot, dir, s.vfx_level, 180.0))


static func _shatter(s: HaeryongSkill, ctx: SkillContext, center: Vector2, dir: Vector2) -> void:
	if ctx.stopped or not is_instance_valid(ctx.player) or ctx.player.is_dead() or s.fan == null:
		return
	center = ctx.player.global_position
	var done := completed(s)  # 그림이 용뿐이니 닿는 끝도 용의 끝
	var reach := s.fan_reach() * (1.0 if done else s.shatter_k)
	for i in (0 if done else LUMPS):  # 용의 몸이 있던 자리에서 쪽빛 물마루 덩이가 바깥으로 달려 나간다 (덩이마다 크기·각도 다르게)
		var f := s.fan.duplicate() as FanWaveData
		f.deg = 40.0
		f.crests = 1
		f.crack_max = 1
		f.wave_time = SHATTER_TIME
		f.fade_time = SHATTER_FADE
		f.start_px = reach * 0.4
		f.crest_start_scale = 0.5
		f.crest_size = s.fan.crest_size * VfxRng.range_f(2.2, 3.0)
		f.tint = Color(0.2, 0.33, 0.62, 0.85)  # 용 비늘 쪽빛 (그림에 곱해지므로 밝게), 반투명이라 결이 비침; 흰 마루는 앞 가장자리에 덧그림
		var span := deg_to_rad(SHATTER_DEG * 0.8)
		var a := dir.rotated(lerpf(-span, span, (i + 0.5) / float(LUMPS)) * 0.5 + VfxRng.range_f(-0.12, 0.12))
		var rr := reach * VfxRng.range_f(0.82, 1.0) + s.ring_edge_px
		FanWaveFx.spawn(ctx, f, center, a, rr, s.vfx_level)
		var top := f.duplicate() as FanWaveData  # 마루 위쪽 셋째쯤에만 물들이지 않은 흰 마루
		top.crest_size = Vector2(f.crest_size.x * 1.28, f.crest_size.y * 0.6)
		top.tint = Color(1, 1, 1, 0.92)
		FanWaveFx.spawn(ctx, top, center, a, rr + f.crest_size.y * 0.32, s.vfx_level)
	if s.fan.burst_vfx != null and not done:
		Feedback.vfx_burst(s.fan.burst_vfx, center + dir * reach * 0.6, dir, s.vfx_level, reach * 0.4)
	var half := deg_to_rad(SHATTER_DEG) * 0.5 + 0.1
	for en in ctx.enemies_in_radius(center, reach + s.ring_edge_px):
		var off := en.global_position - center
		if absf(dir.angle_to(off)) > half:
			continue
		var delay := 0.0 if done else SHATTER_TIME * clampf(off.length() / maxf(reach, 1.0), 0.0, 1.0)
		var who := en.get_instance_id()
		TickDelay.after(ctx.player, delay, func() -> void:
			if ctx.stopped or not is_instance_valid(ctx.player):
				return
			var t := instance_from_id(who) as Enemy
			if t == null or not is_instance_valid(t):
				return
			ComboSteps.push_out(t, center, s.shatter_launch, s.knockback)
			ctx.hit(t, maxi(roundi(s.damage * s.shatter_ratio * (s.shatter_boss_k if t.data != null and t.data.is_boss else 1.0)), 1), false))
