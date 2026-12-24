class_name HaeilCut
extends RefCounted
## 해일검기 '칼로 해일을 베어 낸다' 연출 실행 (HaeilCutData, HaeilSkill.cut). 그림·박자·소리만 — 판정·피해·범위는 HaeilSkill 그대로.


## 물결을 꾸밀 때 (트리에 들어가기 전): 검기 물마루 그림·겹·잔상, 칼선에서 솟는 늘어남. 칼선은 모든 칸 (사용자 12-08 '통짜로 나가').
static func configure(cut: HaeilCutData, pr: Projectile, k: float, _full: bool = false) -> void:
	if cut == null:
		return
	if cut.slash_tex and cut.slash_len_k > 0.0:  # 칼선이 있으면: 물결이 칼선에서 태어남
		pr.art_below_strips = cut.slash_over
		if cut.emerge:
			pr.emerge_px = cut.slash_ahead_px
			pr.emerge_delay = cut.emerge_delay
	if cut.wave_art:
		pr.art = cut.wave_art
	if cut.art_size != Vector2.ZERO:
		pr.art_size = cut.art_size
	if cut.hit_body.has_area():
		pr.hit_body = cut.hit_body
	if cut.blades.x >= 0 and cut.blades.y >= 0:
		pr.blades = roundi(lerpf(cut.blades.x, cut.blades.y, k))
	if cut.ghosts >= 0:
		pr.ghosts = cut.ghosts
	if cut.back_alpha >= 0.0:
		pr.back_alpha = cut.back_alpha
	if cut.launch >= 0.0:
		pr.launch_stretch = cut.launch


## 놓는 순간 (물결을 낸 뒤): 칼선·몸 동작·칼빛 줄·멈칫, 끝 부서짐 예약. full = 가득.
static func on_release(s: HaeilSkill, ctx: SkillContext, dir: Vector2, full: bool, p: Projectile) -> void:
	var cut := s.cut
	if cut == null or ctx.player == null or dir == Vector2.ZERO:
		return
	var big := full or not cut.full_only
	var at := ctx.player.global_position
	var d := dir.normalized()
	if cut.lunge and BodyMotion.owns(ctx.player, s):  # 남의 몸(빌린 기술)은 내딛지 않음
		BodyMotion.lunge(ctx.player, s, d)
	if cut.slash_tex and cut.slash_len_k > 0.0:  # 칼선은 모든 칸 (1~3칸도 칼에서 나가게, 사용자 12-08 '통짜로 나가')
		var w := s.aim_width(1.0 if full else 0.5)
		var mid := at + d * cut.slash_ahead_px
		var half := d * w * cut.slash_len_k * 0.5
		Feedback.vfx_strip(cut.slash_tex, mid - half, mid + half, w * cut.slash_width_k, cut.slash_time, cut.slash_reveal,
			cut.slash_bright)
		if full and s.full_back == HaeilBack.Mode.BOTH:  # 뒤로도 나가는 물결 (앞뒤 쓸기): 뒤 칼선에서 솟게 (몸에서 나가 보이지 않게)
			var back := at - d * cut.slash_ahead_px
			Feedback.vfx_strip(cut.slash_tex, back + half, back - half, w * cut.slash_width_k, cut.slash_time, cut.slash_reveal,
				cut.slash_bright)
	if cut.streak_tex and cut.streaks > 0:
		var side := Vector2(-d.y, d.x)
		var w2 := s.aim_width(1.0 if full else 0.5)
		for i in cut.streaks:  # 물결 폭 안에 고르게, 영웅 앞에서 길 쪽으로
			var off := side * w2 * (float(i + 1) / (cut.streaks + 1) - 0.5) * 0.8
			Feedback.vfx_strip(cut.streak_tex, at + off + d * 40.0, at + off + d * (40.0 + cut.streak_len_px), 18.0,
				cut.streak_time, cut.streak_time * 0.5)
	if big and cut.hold_time > 0.0 and ctx.hit_stop_enabled and ctx.player.is_inside_tree():
		# 가득 놓기 멈춤(ChargeScaling.full_release_stop)이 끝난 뒤에 슬로 — 겹치면 더 긴 슬로가 짧은 멈춤을 덮어 지운다 (검토 12-08)
		var tree := ctx.player.get_tree()
		var after := s.charge_scaling.full_release_stop if full and s.charge_scaling else 0.0
		if after > 0.0:
			tree.create_timer(after, true, false, true).timeout.connect(func() -> void:
				GameTime.stop(tree, cut.hold_time, cut.hold_scale, cut.hold_time * 0.4, true, 0.0, &"yi_haeil_hold"))
		else:
			GameTime.stop(tree, cut.hold_time, cut.hold_scale, cut.hold_time * 0.4, true, 0.0, &"yi_haeil_hold")
	if big and cut.break_vfx and p and is_instance_valid(p):
		var when := maxf(p.lifetime * cut.break_at, 0.05)
		var ref: WeakRef = weakref(p)  # 물결이 먼저 지워질 수 있다
		TickDelay.after(ctx.player, when, func() -> void:
			var w := ref.get_ref() as Projectile
			if w and w.is_inside_tree():
				Feedback.vfx_burst(cut.break_vfx, w.global_position, w.direction, s.vfx_level)
				if cut.break_sfx != &"" and Feedback.instance:
					Feedback.instance.play(cut.break_sfx, 0.05))
