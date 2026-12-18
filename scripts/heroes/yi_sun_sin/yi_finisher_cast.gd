class_name YiFinisherCast
extends RefCounted
## 해룡참 부채 시전의 '순신 4타 틀' 정리판 A·사임당식 (YiFinisherFrame, 12-18). 판정(부채 대상·피해·밀기·겹물결·소용돌이)은
## HaeryongSkill과 같고, 다른 것은 (1) 그림 층 (2) 판정 시각을 hit_window 안에 모음 (3) 칼 박힘 멈춤을 마지막 판정에.


static func cast(s: HaeryongSkill, ctx: SkillContext, center: Vector2, dir: Vector2, targets: Array[Enemy], f: YiFinisherFrame) -> SkillRun:
	var reach := s.fan_reach()
	var r := reach + s.ring_edge_px
	var path := Callable()
	var splash := Callable()  # 사임당식 정점 붓 터짐: 마지막 판정(멈춤)과 같은 순간
	if f.mode == YiFinisherFrame.Mode.CLEAN:
		var head := InkDragonFx.spawn(ctx, f.clean_dragon, center, dir, r, s.fan.deg, s.vfx_level)
		if head:
			path = func(p: float) -> Vector2: return center + head.point(p)
	else:
		var arc := BrushArcFx.spawn(ctx, f.brush, center, dir, r, s.fan.deg, f.hit_window, s.vfx_level)
		if arc:
			path = func(p: float) -> Vector2: return center + arc.point(p)
			var at := center + arc.point(1.0)
			var k := GrowthStep.k(f.brush.size_by_stage, s.vfx_level)
			splash = func(delay: float) -> void: PaintStampFx.later(ctx, f.brush, at, dir, delay, k)
	if s.element != &"":
		ElementEvents.emit(s.element, center + dir * reach * 0.5, reach * 0.5)
	Feedback.impact_haptic()
	s.whirl_at(ctx, center + dir * reach * 0.5, reach * 0.5, dir)
	for b in range(1, s.beats):
		s.fan_again(ctx, center, dir, s.beat_interval * b)
	var delays := delays_of(s, f, center, dir, targets)
	if f.mode == YiFinisherFrame.Mode.CLEAN and f.clean_beats:
		FxBeatPlay.play(f.clean_beats, s.vfx_level, center, dir, r, path, FxBeatPlay.hits_of(targets, 0.0, delays))
	var bite := ctx.finisher_bite
	var last := last_target(targets, delays)
	if f.bite_at_apex and bite:
		ctx.finisher_bite = null  # 칼 박힘은 마지막 판정(정점)에서 한 번
	if splash.is_valid() and last == null:
		splash.call(f.hit_window)  # 맞는 적이 없으면 붓끝이 끝에 닿는 시각에
	return ctx.sweep_timed(center, targets, func(en: Enemy) -> bool:
		if en == last:
			if f.bite_at_apex and bite:
				ctx.finisher_bite = bite
			if splash.is_valid():
				splash.call(0.0)
		ComboSteps.push_out(en, center, s.launch_px, s.knockback)
		return ctx.hit(en, s.damage), f.hit_window, delays)


## 맞는 시각: 몸 앞(near_share 안)은 바로, 그 너머는 붓끝·용 머리가 그 각도를 지날 때 — 모두 hit_window 안.
static func delays_of(s: HaeryongSkill, f: YiFinisherFrame, center: Vector2, dir: Vector2, targets: Array[Enemy]) -> PackedFloat32Array:
	var dd := f.timing()
	var half := deg_to_rad(s.fan.deg) * 0.5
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
