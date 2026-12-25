class_name HaeryongForms
extends RefCounted
## 순신 해룡참 변형 둘 (32, 메인 12-26): 둘 다 '휘감기 한 번 + 큰 것 한 번'. 있는 용 그림·물마루 붓만 쓴다.
## 무는 용 (bite_reach > 0): 휘감은 뒤 숨 BITE_BREATH초, 그 안 가장 센 적에게 용 한 마리가 곧장 뻗어 BITE_FLY초에 문다. 머리가 1.3배로 커지며
##  크게 한 번 맞고 물보라 한 번, 몸은 꼬리부터 풀린다. 닿기 BITE_LOCK초 전에 자리를 못박아 비킨 적은 빗나간다. 센 적이 없으면 가장 가까운 적.
## 부서지는 용 (shatter_k > 0): 휘감는 끝에서 물마루가 앞 부채(SHATTER_DEG도) 가득 한 번 터져 나가 (닿는 끝 = 완성의 shatter_k배) 졸병을 바깥으로 민다.

const BITE_BREATH := 0.08
const BITE_FLY := 0.15
const BITE_PULL := 0.06  ## 뒤로 당긴 자리에서 튀어 나오는 시간 (당김 PULL_PX)
const PULL_PX := 20.0
const BITE_HEAD_K := 1.3
const SHATTER_DEG := 200.0
const SHATTER_TIME := 0.2
const SHATTER_FADE := 0.1
const LUMPS := 4


static func after(s: HaeryongSkill, ctx: SkillContext, center: Vector2, dir: Vector2) -> void:
	if ctx == null or not is_instance_valid(ctx.player):
		return
	var wrap := YiFinisherFrame.get_default().hit_window
	if s.bite_reach > 0.0:
		TickDelay.after(ctx.player, wrap, func() -> void:  # 휘감은 용이 옅어지는 동안 새 용이 어깨 옆에서 머리를 쳐든다
			_scatter(ctx)
			_bite(s, ctx))
	if s.shatter_k > 0.0:
		TickDelay.after(ctx.player, wrap, func() -> void: _shatter(s, ctx, center, dir))


## 휘감은 용을 먹으로 흩어 걷는다 (새 용이 겹쳐 두 번째 용으로 안 읽히는 것 방지).
static func _scatter(ctx: SkillContext) -> void:
	if ctx == null or not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree():
		return
	for n in ctx.player.get_tree().get_nodes_in_group(InkDragonFx.GROUP):
		var d := n as InkDragonFx
		if d == null or not is_instance_valid(d):
			continue
		d.remove_from_group(InkDragonFx.GROUP)
		var tw := d.create_tween()
		tw.tween_property(d, "modulate:a", 0.0, 0.08)
		tw.tween_callback(d.queue_free)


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


static func _bite(s: HaeryongSkill, ctx: SkillContext) -> void:
	if ctx.stopped or not is_instance_valid(ctx.player) or ctx.player.is_dead():
		return
	var center := ctx.player.global_position
	var en := pick(ctx, center, s.bite_reach)
	if en == null:
		return
	var at := en.global_position  # 쳐든 순간 자리를 못박는다
	var who := en.get_instance_id()
	var to := at - center
	var dist := to.length()
	var dir := to / maxf(dist, 1.0)
	var d := YiFinisherFrame.get_default().clean_dragon.live().duplicate() as InkDragonData
	d.fresh_look = null
	d.sweep_time = BITE_FLY
	d.body_len = 0.35
	d.coil_k = 1.0  # 끝에서 더 안 간다
	d.rise_from = 0.35
	d.wobble_px = 6.0
	var head_len := d.head_size.x * (1.0 - d.head_neck) * BITE_HEAD_K  # 목 자리에서 이빨 끝까지 (닿을 때 1.3배)
	var neck := maxf(dist - en.body_radius * en.size_mult * 0.4 - head_len, 50.0)  # 이빨이 대장 몸 안쪽에 닿는 자리
	var fx := InkDragonFx.spawn(ctx, d, center, dir, neck / maxf(d.radius_k, 0.1), 14.0, s.vfx_level)
	if fx:
		fx.remove_from_group(InkDragonFx.GROUP)
		fx.swell_in = BITE_FLY
		fx.swell_to = BITE_HEAD_K
		fx.linger = 0.04
		fx._t = 0.04  # 처음부터 보임
		fx.set_process(false)  # 숨 동안 머리를 쳐든 채 선다
		fx.global_position = center - dir * PULL_PX
		fx.queue_redraw()
		TickDelay.after(ctx.player, BITE_BREATH, func() -> void:
			if not is_instance_valid(fx):
				return
			fx.set_process(true)  # 머리부터 온전히 보이며 날아간다 (몸이 따라오고 뒤쪽부터 풀림)
			fx.create_tween().tween_property(fx, "global_position", center, BITE_PULL).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD))
		TickDelay.after(ctx.player, BITE_BREATH + BITE_FLY - 0.1, func() -> void:
			if is_instance_valid(fx):
				fx.z_index = 12)  # 닿는 0.1초만 대장 앞 층
	TickDelay.after(ctx.player, BITE_BREATH + BITE_FLY, func() -> void:
		if ctx.stopped or not is_instance_valid(ctx.player):
			return
		var t := instance_from_id(who) as Enemy
		if t == null or not is_instance_valid(t) or t.global_position.distance_to(at) > 70.0:
			return  # 비켜섰다
		ComboSteps.push_out(t, center, 0.0, s.knockback * 0.3)
		ctx.hit(t, maxi(roundi(s.damage * s.bite_ratio), 1), true)
		Feedback.shake(6.0)
		if s.fan != null:
			var foot := t.global_position + Vector2(0.0, t.body_radius * t.size_mult * 0.5)  # 대장 발밑
			Feedback.vfx_burst(s.fan.burst_vfx, foot, dir, s.vfx_level, 180.0))


static func _shatter(s: HaeryongSkill, ctx: SkillContext, center: Vector2, dir: Vector2) -> void:
	if ctx.stopped or not is_instance_valid(ctx.player) or ctx.player.is_dead() or s.fan == null:
		return
	center = ctx.player.global_position
	var reach := s.fan_reach() * s.shatter_k
	for i in LUMPS:  # 용의 몸이 있던 자리에서 쪽빛 물마루 덩이가 바깥으로 달려 나간다 (덩이마다 크기·각도 다르게)
		var f := s.fan.duplicate() as FanWaveData
		f.deg = 40.0
		f.crests = 1
		f.crack_max = 1
		f.wave_time = SHATTER_TIME
		f.fade_time = SHATTER_FADE
		f.start_px = reach * 0.4
		f.crest_start_scale = 0.5
		f.crest_size = s.fan.crest_size * VfxRng.range_f(2.2, 3.0)
		f.tint = Color(0.26, 0.48, 0.9, 0.97)  # 용 비늘과 같은 짙은 쪽빛 (흰 마루는 아래 덧그림)
		var span := deg_to_rad(SHATTER_DEG * 0.8)
		var a := dir.rotated(lerpf(-span, span, (i + 0.5) / float(LUMPS)) * 0.5 + VfxRng.range_f(-0.12, 0.12))
		var rr := reach * VfxRng.range_f(0.82, 1.0) + s.ring_edge_px
		FanWaveFx.spawn(ctx, f, center, a, rr, s.vfx_level)
		var top := f.duplicate() as FanWaveData  # 마루 위쪽 셋째쯤에만 물들이지 않은 흰 마루
		top.crest_size = Vector2(f.crest_size.x * 0.85, f.crest_size.y * 0.42)
		top.tint = Color(1, 1, 1, 0.92)
		FanWaveFx.spawn(ctx, top, center, a, rr + f.crest_size.y * 0.3, s.vfx_level)
	if s.fan.burst_vfx != null:
		Feedback.vfx_burst(s.fan.burst_vfx, center + dir * reach * 0.6, dir, s.vfx_level, reach * 0.4)
	var half := deg_to_rad(SHATTER_DEG) * 0.5 + 0.1
	for en in ctx.enemies_in_radius(center, reach + s.ring_edge_px):
		var off := en.global_position - center
		if absf(dir.angle_to(off)) > half:
			continue
		var delay := SHATTER_TIME * clampf(off.length() / maxf(reach, 1.0), 0.0, 1.0)
		var who := en.get_instance_id()
		TickDelay.after(ctx.player, delay, func() -> void:
			if ctx.stopped or not is_instance_valid(ctx.player):
				return
			var t := instance_from_id(who) as Enemy
			if t == null or not is_instance_valid(t):
				return
			ComboSteps.push_out(t, center, s.shatter_launch, s.knockback)
			ctx.hit(t, maxi(roundi(s.damage * s.shatter_ratio * (s.shatter_boss_k if t.data != null and t.data.is_boss else 1.0)), 1), false))
