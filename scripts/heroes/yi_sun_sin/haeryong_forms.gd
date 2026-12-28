class_name HaeryongForms
extends RefCounted
## 순신 해룡참 변형 둘 (32, 메인 12-26): 둘 다 '휘감기 한 번 + 큰 것 한 번'. 있는 용 그림만 쓴다.
## 무는 용 (bite_reach > 0): 휘감은 뒤 그 용들이 모여 한 마리가 되어 그 안 가장 센 적을 BITE_AT초 뒤에 크게 문다. 모이기 시작할 때 자리를 못박아
##  비킨 적은 빗나간다. 센 적이 없으면 가장 가까운 적.
## 부서지는 용 (shatter_k > 0, 고른 때만 — 완성은 안 부서진다): 용들이 함께 문 뒤 그 몸이 조각나 앞 부채로 튀어 나가 (닿는 끝 = shatter_k배) 졸병을 바깥으로 민다. 그림은 YiDragonBraid의 조각.

const BITE_AT := 0.22  ## 다 휘감은 뒤 이빨이 닿기까지(초)
const BURST_HIT := 0.7  ## 부서지는 용: 맨 끝의 적이 맞는 때 (터져 나가는 시간 대비. 이때 그림은 10분의 9까지 나갔다)


static func after(s: HaeryongSkill, ctx: SkillContext, center: Vector2, dir: Vector2) -> void:
	if ctx == null or not is_instance_valid(ctx.player):
		return
	var wrap := YiBraidData.get_default().bite_all if s.beats > 1 else YiFinisherFrame.get_default().hit_window  # 꽈배기가 다 문 뒤
	var gen := CastLife.zone_of(ctx)  # 시전 때의 구역 (넘긴 뒤에는 옛 자리를 치지 않는다)
	if s.bite_reach > 0.0:
		TickDelay.after(ctx.player, wrap, func() -> void:
			_bite(s, ctx, center, dir, gen))
	if s.shatter_k > 0.0:
		TickDelay.after(ctx.player, wrap, func() -> void: _shatter(s, ctx, center, dir, gen))


## 물러 갈 용: 방금 문 꽈배기, 한 마리였으면 그 자리에서 이어 그린 용.
static func _biter(s: HaeryongSkill, ctx: SkillContext, center: Vector2, dir: Vector2) -> YiDragonBraid:
	for x in ctx.player.get_tree().get_nodes_in_group(InkDragonFx.GROUP):
		var d := x as InkDragonFx
		if d == null or not is_instance_valid(d) or d.is_queued_for_deletion():
			continue
		d.remove_from_group(InkDragonFx.GROUP)
		if d is YiDragonBraid:
			return d as YiDragonBraid
		d.queue_free()
		if s.beats < 2:
			var lone := YiDragonBraid.lone(s, ctx, center, dir)
			if lone:  # 휘감던 용이 과녁을 따라 굽힌 길 그대로
				lone.dir = d.dir
				lone.pull = d.pull
			return lone
	return YiDragonBraid.lone(s, ctx, center, dir) if s.beats < 2 else null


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


static func _bite(s: HaeryongSkill, ctx: SkillContext, from: Vector2, dir: Vector2, gen: int) -> void:
	if ctx.stopped or CastLife.over(ctx, gen):
		return
	var center := from  # 시전 자리: 순신이 그새 떠나도 용은 제자리에서 문다 (33)
	var en := pick(ctx, center, s.bite_reach)
	if en == null:
		return
	var at := en.global_position  # 모이기 시작할 때 자리를 못박는다
	var who := en.get_instance_id()
	var body := en.body_radius * en.size_mult
	var waist := Vector2(0.0, -body * 0.5)
	var bite_dir := (at - center).normalized()
	var fx := _biter(s, ctx, from, dir)
	if fx:
		fx.gather(at + waist - fx.global_position, body, BITE_AT)
	TickDelay.after(ctx.player, BITE_AT, func() -> void:  # 이빨이 닿는 틀
		if ctx.stopped or CastLife.over(ctx, gen):
			return
		var t := instance_from_id(who) as Enemy
		if t == null or not is_instance_valid(t) or t.global_position.distance_to(at) > 70.0:
			return  # 비켜섰다
		ComboSteps.push_out(t, center, 0.0, s.knockback * 0.3)
		ctx.hit(t, maxi(roundi(s.damage * s.bite_ratio), 1), true)
		Feedback.shake(6.0)
		if s.fan != null:
			var foot := t.global_position + waist  # 무는 자리 (허리께)
			Feedback.vfx_burst(s.fan.burst_vfx, foot, bite_dir, s.vfx_level, 180.0)
			YiBiteSplash.spawn(ctx, t.global_position, bite_dir, 1.15))


static func _shatter(s: HaeryongSkill, ctx: SkillContext, center: Vector2, dir: Vector2, gen: int) -> void:
	if ctx.stopped or CastLife.over(ctx, gen) or s.fan == null:
		return
	# center = 그림이 서 있는 시전 자리 그대로 (영웅이 옆으로 내달아도 용 그림과 피해가 같은 자리, 아스트라 12-27 6번)
	var burst := s.beats > 1  # 한 마리면 터져 나가는 그림이 없으니 용의 끝까지만
	var reach := s.fan_reach() * (s.shatter_k if burst else 1.0)
	var half := deg_to_rad(s.fan_deg()) * 0.5 + 0.15  # 부채 판정과 같은 각
	for en in ctx.enemies_in_radius(center, reach + s.ring_edge_px):
		var off := en.global_position - center
		if absf(dir.angle_to(off)) > half:
			continue
		var delay := 0.0 if not burst else YiBraidData.get_default().burst_time * BURST_HIT * clampf(off.length() / maxf(reach, 1.0), 0.0, 1.0)
		var who := en.get_instance_id()
		TickDelay.after(ctx.player, delay, func() -> void:
			if ctx.stopped or CastLife.over(ctx, gen):
				return
			var t := instance_from_id(who) as Enemy
			if t == null or not is_instance_valid(t):
				return
			var now := t.global_position - center  # 닿는 순간 다시 본다: 그새 부채 밖으로 빠졌으면 빗나간다
			if now.length() > reach + s.ring_edge_px or absf(dir.angle_to(now)) > half:
				return
			ComboSteps.push_out(t, center, s.shatter_launch, s.knockback)
			ctx.hit(t, maxi(roundi(s.damage * s.shatter_ratio * (s.shatter_boss_k if t.data != null and t.data.is_boss else 1.0)), 1), false))
