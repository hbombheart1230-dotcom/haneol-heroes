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
const LUMP_DEG := 40.0
const SHATTER_STEP := 0.03


static func after(s: HaeryongSkill, ctx: SkillContext, center: Vector2, dir: Vector2) -> void:
	if ctx == null or not is_instance_valid(ctx.player):
		return
	var wrap := YiFinisherFrame.get_default().hit_window
	if s.bite_reach > 0.0:
		TickDelay.after(ctx.player, wrap, func() -> void:  # 휘감은 용이 옅어지는 동안 새 용이 어깨 옆에서 머리를 쳐든다
			_bite(s, ctx, _scatter(ctx)))
	if s.shatter_k > 0.0:
		TickDelay.after(ctx.player, wrap, func() -> void: _shatter(s, ctx, center, dir))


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
	var near: Array[Enemy] = []
	for en in ctx.enemies_in_radius(center, reach):
		if en.health != null:
			near.append(en)
	return StrongestFoe.of(StrongestFoe.fair(near, center))  # 340 안·화면 안의 가장 센 적 (숨은·세운 것은 안 고름)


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
		if t == null or not is_instance_valid(t) or t.global_position.distance_to(at) > 70.0 or not StrongestFoe.fair([t] as Array[Enemy], center).has(t):
			return  # 비켜섰거나 화면 밖으로 나갔다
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
	var reach := s.fan_reach() * s.shatter_k
	var lumps: Array[Vector2] = []  # (덩이 각, 덩이가 닿는 끝): 맞는 자리 = 그려진 덩이가 덮는 자리
	for i in LUMPS:  # 용의 몸이 있던 자리에서 쪽빛 물마루 덩이가 바깥으로 달려 나간다 (덩이마다 크기·각도 다르게)
		var f := s.fan.duplicate() as FanWaveData
		f.deg = LUMP_DEG
		f.crests = 1
		f.crack_max = 1
		f.wave_time = SHATTER_TIME
		f.fade_time = SHATTER_FADE
		f.start_px = reach * 0.4
		f.crest_start_scale = 0.5
		f.crest_size = s.fan.crest_size * VfxRng.range_f(2.2, 3.0)
		f.tint = Color(0.2, 0.33, 0.62, 0.85)  # 용 비늘 쪽빛 (그림에 곱해지므로 밝게), 반투명이라 결이 비침
		var span := deg_to_rad(SHATTER_DEG * 0.8)
		var a := dir.rotated(lerpf(-span, span, (i + 0.5) / float(LUMPS)) * 0.5 + VfxRng.range_f(-0.12, 0.12))
		var rr := reach * VfxRng.range_f(0.82, 1.0) + s.ring_edge_px
		FanWaveFx.spawn(ctx, f, center, a, rr, s.vfx_level)
		lumps.append(Vector2(a.angle(), rr))
	var top := s.fan.duplicate() as FanWaveData  # 맨 앞에 끊기지 않는 흰 물마루 한 줄 (덩이들이 하나의 터지는 물결로 읽히게)
	top.deg = SHATTER_DEG * 0.85
	top.crests = 1
	top.crack_max = 1
	top.wave_time = SHATTER_TIME
	top.fade_time = SHATTER_FADE
	top.start_px = reach * 0.4
	top.crest_start_scale = 0.5
	top.crest_size = Vector2(s.fan.crest_size.x * 2.6, s.fan.crest_size.y * 1.1)
	top.tint = Color(1, 1, 1, 0.92)
	FanWaveFx.spawn(ctx, top, center, dir, reach + s.ring_edge_px + top.crest_size.y * 0.3, s.vfx_level)
	if s.fan.burst_vfx != null:
		Feedback.vfx_burst(s.fan.burst_vfx, center + dir * reach * 0.6, dir, s.vfx_level, reach * 0.4)
	var hit: Dictionary = {}
	var steps := int(SHATTER_TIME / SHATTER_STEP)
	for k in range(1, steps + 1):  # 닿는 때에 그 자리에서 다시 판정: 물이 지나는 끝(front)이 적에게 닿았을 때 덩이가 덮고 있으면 맞는다
		var front := lerpf(reach * 0.4, reach + s.ring_edge_px, float(k) / float(steps))
		TickDelay.after(ctx.player, SHATTER_STEP * k, func() -> void:
			if ctx.stopped or not is_instance_valid(ctx.player) or ctx.player.is_dead():
				return
			var near: Array[Enemy] = []
			for en in ctx.enemies_in_radius(center, front):
				if not hit.has(en.get_instance_id()):
					near.append(en)
			for t in StrongestFoe.in_sight(near):
				if not _covered(lumps, center, t.global_position, SkillContext.edge_of(t)):
					continue
				hit[t.get_instance_id()] = true
				ComboSteps.push_out(t, center, s.shatter_launch, s.knockback)
				ctx.hit(t, maxi(roundi(s.damage * s.shatter_ratio * (s.shatter_boss_k if t.data != null and t.data.is_boss else 1.0)), 1), false))


## 덩이(각, 끝)들 가운데 하나가 p를 덮는가 (덩이 부채 폭 LUMP_DEG, 닿는 끝 안, 적 몸 반지름만큼 너그럽게).
static func _covered(lumps: Array[Vector2], center: Vector2, p: Vector2, body: float) -> bool:
	var off := p - center
	for l in lumps:
		if off.length() <= l.y + body and absf(angle_difference(l.x, off.angle())) <= deg_to_rad(LUMP_DEG) * 0.5 + atan2(body, maxf(off.length(), 1.0)):
			return true
	return false
