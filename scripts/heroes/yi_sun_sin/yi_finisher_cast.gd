class_name YiFinisherCast
extends RefCounted
## 해룡참 부채 시전의 '순신 효과' 정리판·사임당식 (YiFinisherFrame, 12-18): 두 값 모두 같은 손그림 용 + 정점 박자. 판정(부채 대상·피해·밀기·겹물결·거듭 베기)은
## HaeryongSkill과 같고, 다른 것은 (1) 그림 층 (2) 판정 시각을 hit_window 안에 모음 (3) 칼 박힘 멈춤을 마지막 판정에.


static func cast(s: HaeryongSkill, ctx: SkillContext, center: Vector2, dir: Vector2, targets: Array[Enemy], f: YiFinisherFrame) -> SkillRun:
	var reach := s.fan_reach()
	var r := reach + s.ring_edge_px
	var path := Callable()
	var braided := s.ribs and s.beats > 1
	var head: InkDragonFx = YiDragonBraid.play(s, ctx, center, dir) if braided else YiSwingStroke.brush_node(InkDragonFx.spawn(ctx, f.clean_dragon, center, dir, r, s.fan_deg(), s.vfx_level)) as InkDragonFx  # 정리판·사임당식 같은 용 (사임당식은 부풂·머묾)
	if head:
		head.edge_fit = true
		if not braided:  # 한 마리도 무는 순간만 머리가 적 위로
			var b := YiBraidData.get_default()
			head.beat = f
			head.lift(b.over_z, f.hit_window - b.over_before, f.hit_window + b.over_after)
		if targets.size() == 1:  # 과녁이 하나 (대장전): 부채 끝이 아니라 그 적 앞에서 멈칫했다가 문다
			var one: Array[int] = [targets[0].get_instance_id()]
			head.hunt(targets[0], func() -> bool: return not s.still_near(one, center, dir).is_empty())
		path = func(p: float) -> Vector2: return center + head.point(p)
	if s.element != &"":
		ElementEvents.emit(s.element, center + dir * reach * 0.5, reach * 0.5)
	Feedback.impact_haptic()
	for b in (range(1, s.beats) if not s.ribs else []):
		s.fan_again(ctx, center, dir, s.beat_interval * b, b)
	s.recut(ctx, center, dir)
	var braid := head as YiDragonBraid
	var window := braid.bite_at(0) if braid else f.hit_window  # 첫 용이 무는 때
	YiBiteSplash.after(s, ctx, center, head, window)
	var delays := delays_of(s, f, center, dir, targets, braid)
	if f.clean_beats:
		FxBeatPlay.play(f.clean_beats, s.vfx_level, center, dir, r, path, FxBeatPlay.hits_of(targets, 0.0, delays))
	var bite := ctx.finisher_bite
	var last := last_target(targets, delays)
	var last_id := last.get_instance_id() if last else 0  # 번호로 쥔다: 판정 사이에 그 적이 지워지면 노드를 쥔 람다가 오류 줄을 낸다
	if f.bite_at_apex and bite:
		ctx.finisher_bite = null  # 칼 박힘은 마지막 판정(정점)에서 한 번
	var shared := AnswerSplit.shares(targets, center, dir)  # 답 물건은 겨눈 하나만 온 피해 (12-23)
	return ctx.sweep_timed(center, targets, func(en: Enemy) -> bool:
		var who: Array[int] = [en.get_instance_id()]
		if s.still_near(who, center, dir).is_empty():
			return false  # 그새 멀리 비켜섰다 (33: 맞는 때가 늦어진 만큼)
		if ctx.player.is_dashing():
			ctx.hit_stop_enabled = false  # 4타 뒤 바로 내달으면 늦은 물기가 내닫기를 멈칫하게 하지 않는다
		if en.get_instance_id() == last_id:
			if f.bite_at_apex and bite:
				ctx.finisher_bite = bite
		if not braided and not (s.bite_reach > 0.0 and targets.size() == 1):  # 꽈배기는 마지막 용이 민다. 무는 용이 곧 물 하나뿐인 적은 밀지 않는다 (밀면 큰 물기가 헛문다, 미는 것은 큰 물기가)
			ComboSteps.push_out(en, center, s.launch_px, s.knockback)
		return ctx.hit(en, AnswerSplit.dmg(shared, en, s.dmg_on(en, s.damage))), window, delays)


## 맞는 시각: 몸 앞(near_share 안)은 바로, 그 너머는 용 머리가 그 각도를 지날 때, 과녁이 하나뿐이면 무는 때 — 모두 무는 때 안. 꽈배기(braid)면 첫 용의 길.
static func delays_of(s: HaeryongSkill, f: YiFinisherFrame, center: Vector2, dir: Vector2, targets: Array[Enemy], braid: YiDragonBraid = null) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for en in targets:
		var t := 0.0
		if targets.size() == 1:  # 하나뿐이면 무는 때에
			out.append(braid.bite_at(0) if braid else f.hit_window)
			continue
		if en.global_position.distance_to(center) > s.fan.near_share * s.fan_reach():
			var p := s.fan_p(center, dir, en.global_position)
			t = braid.when_at(0, p) if braid else f.pass_at(p)
		out.append(t)
	return out


## 가장 늦게 맞는 적 (정점). 없으면 null.
static func last_target(targets: Array[Enemy], delays: PackedFloat32Array) -> Enemy:
	var best: Enemy = null
	var bt := -1.0
	for i in targets.size():
		if delays[i] >= bt:
			bt = delays[i]
			best = targets[i]
	return best
