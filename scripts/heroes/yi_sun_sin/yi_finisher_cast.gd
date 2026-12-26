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
		if not braided:  # 한 마리도 끝에서 머리만 0.1초 적 위로
			var b := YiBraidData.get_default()
			head.lift(b.over_z, f.timing().sweep_time - b.over_before, f.timing().sweep_time + b.over_after)
		path = func(p: float) -> Vector2: return center + head.point(p)
	if s.element != &"":
		ElementEvents.emit(s.element, center + dir * reach * 0.5, reach * 0.5)
	Feedback.impact_haptic()
	for b in (range(1, s.beats) if not s.ribs else []):
		s.fan_again(ctx, center, dir, s.beat_interval * b, b)
	s.recut(ctx, center, dir)
	var delays := delays_of(s, f, center, dir, targets)
	if f.clean_beats:
		FxBeatPlay.play(f.clean_beats, s.vfx_level, center, dir, r, path, FxBeatPlay.hits_of(targets, 0.0, delays))
	var bite := ctx.finisher_bite
	var last := last_target(targets, delays)
	var last_id := last.get_instance_id() if last else 0  # 번호로 쥔다: 판정 사이에 그 적이 지워지면 노드를 쥔 람다가 오류 줄을 낸다
	if f.bite_at_apex and bite:
		ctx.finisher_bite = null  # 칼 박힘은 마지막 판정(정점)에서 한 번
	var shared := AnswerSplit.shares(targets, center, dir)  # 답 물건은 겨눈 하나만 온 피해 (12-23)
	return ctx.sweep_timed(center, targets, func(en: Enemy) -> bool:
		if en.get_instance_id() == last_id:
			if f.bite_at_apex and bite:
				ctx.finisher_bite = bite
		if not braided:  # 꽈배기는 마지막 용이 민다
			ComboSteps.push_out(en, center, s.launch_px, s.knockback)
		return ctx.hit(en, AnswerSplit.dmg(shared, en, s.dmg_on(en, s.damage))), f.hit_window, delays)


## 맞는 시각: 몸 앞(near_share 안)은 바로, 그 너머는 붓끝·용 머리가 그 각도를 지날 때 — 모두 hit_window 안.
static func delays_of(s: HaeryongSkill, f: YiFinisherFrame, center: Vector2, dir: Vector2, targets: Array[Enemy]) -> PackedFloat32Array:
	var dd := f.timing()
	var half := deg_to_rad(s.fan_deg()) * 0.5
	var out := PackedFloat32Array()
	for en in targets:
		var dist := en.global_position.distance_to(center)
		var t := 0.0
		if dist > s.fan.near_share * s.fan_reach():
			t = InkDragonFx.pass_time(dd, dir, half, dir.angle_to(en.global_position - center)) * f.hit_window / maxf(dd.sweep_time, 0.001)
		out.append(clampf(t, 0.0, f.hit_window))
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
