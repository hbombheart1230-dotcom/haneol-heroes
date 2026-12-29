class_name DeflectCue
extends RefCounted
## 튕겨내기가 보이게 (사용자 2026-12-07 "잘 모르겠어 안보여" → 추천대로 A + C + 가장자리, 조사 노트 deflect_look_12-07.md).
## A 튕기는 순간: 탄 자리(영웅 둘레)에 금·먹 붓 터짐 + 짧은 멈칫 + 쇠 부딪는 "챙".
## C 쏜 적이 맞을 때: 큰 붓 터짐 + 멈칫 + 흔들림. 판에서 처음 튕겼을 때 한 번만 '튕겨내기' 글.
## 가장자리: 쏜 적이 화면 밖에서 맞으면 그쪽 화면 가장자리에 금빛 붓 획을 짧게 (빨강 없음).
## 수치·그림은 ArrowDeflectData (붓 그림만, 글은 우리말). 판정·피해는 그대로.

## 판마다 처음 한 번 (판이 바뀌면 ArrowDeflect.reset이 지움).
static var label_shown: bool = false
## 이 판에서 글을 띄운 수 (label_times까지).
static var label_count: int = 0


## A: 튕긴 순간 (ArrowDeflect.spawn). answer = 필살 답 탄: 글은 답 글 자리에 (늘 하나, PilsalWhy).
static func on_deflect(d: ArrowDeflectData, ctx: SkillContext, at: Vector2, dir: Vector2, answer: bool = false) -> void:
	if d.cue_vfx:
		Feedback.vfx_burst(d.cue_vfx, at, dir, d.cue_level)
	if d.cue_sfx != &"" and Feedback.instance:
		FeedbackAudio.play(Feedback.instance, d.cue_sfx, d.sfx_gap, d.cue_pitch, 0.0, d.cue_db)
	var p := _player(ctx)
	if d.cue_stop > 0.0 and p and ctx.hit_stop_enabled:  # 멈춤 끈 쪽 (시뮬·도우미 영웅)은 멈추지 않음 (검토)
		GameTime.stop_world(p.get_tree(), d.cue_stop, d.stop_scale, 0.0, true, 0.0, &"deflect_cue")
	if d.flash_len > 0.0 and ctx and ctx.fx:  # 금빛 번쩍: 엇갈린 붓 획 둘 (돌아서는 탄 자리)
		var u := dir.normalized() * d.flash_len * 0.5
		ctx.fx.add_slash(at - u, at + u, d.flash_width, d.flash_time, d.color)
		ctx.fx.add_slash(at - u.orthogonal(), at + u.orthogonal(), d.flash_width * 0.7, d.flash_time, d.color)
	if d.first_label != "" and label_count < maxi(d.label_times, 1) and p and ctx.fx:
		label_shown = true
		label_count += 1
		var up := p.global_position + Vector2(0, -d.label_lift)
		if answer:
			PilsalWhy.word(ctx.fx, up, d.first_label, d.color, d.label_size, d.label_dur)
		else:
			ctx.fx.add_label(up, d.first_label, d.color, d.label_size, d.label_dur)


## C: 쏜 적이 맞은 순간 (ArrowDeflect._hit, 피해 뒤). from = 되날아온 방향(획 dir).
static func on_hit(d: ArrowDeflectData, ctx: SkillContext, en: Enemy, from: Vector2, hop: int = 0) -> void:
	if not is_instance_valid(en):
		return
	var p := _player(ctx)
	if d.hit_stop > 0.0 and hop == 0 and p and ctx.hit_stop_enabled:  # 멈칫은 처음 맞음만 (사슬 다섯이 잇따라 멈추면 늘어짐)
		GameTime.stop_world(p.get_tree(), d.hit_stop, d.stop_scale, 0.0, true, 0.0, &"deflect_hit")
	if d.hit_shake > 0.0 and p and ctx.hit_stop_enabled:
		ctx.shake(d.hit_shake)
	if d.hit_big_vfx:
		Feedback.vfx_burst(d.hit_big_vfx, en.global_position, from, 0)
	edge_mark(d, ctx, en.global_position)


## 가장자리: at이 카메라 화면 밖이면 화면 가장자리(안쪽 edge_margin)의 그 방향 자리에 금빛 붓 획. 반환: 그렸으면 그 자리 (시험), 아니면 null.
static func edge_mark(d: ArrowDeflectData, ctx: SkillContext, at: Vector2) -> Variant:
	if d.edge_time <= 0.0 or ctx == null or ctx.fx == null:
		return null
	var p := _player(ctx)
	if p == null:
		return null
	var cam := p.get_viewport().get_camera_2d()
	if cam == null:
		return null
	var half := p.get_viewport().get_visible_rect().size / cam.zoom * 0.5
	var c := CameraView.center(cam)  # 흔들림 뺀 중심 (12-21)
	var spot: Variant = edge_point(c, half, at, d.edge_margin)
	if spot == null:
		return null
	var s: Vector2 = spot
	var dir := (at - c).normalized()
	var side := dir.orthogonal()
	ctx.fx.add_slash(s - side * d.edge_len * 0.5, s + side * d.edge_len * 0.5, d.edge_width, d.edge_time, d.edge_color)  # 가장자리 따라
	ctx.fx.add_slash(s - dir * d.edge_len * 0.35, s, d.edge_width * 0.6, d.edge_time, d.edge_color)  # 그쪽을 가리키는 짧은 획
	return s


## 순수 계산: 화면(가운데 c, 반 크기 half) 밖의 at을 향한 가장자리 자리 (안쪽 margin), at이 화면 안이면 null.
static func edge_point(c: Vector2, half: Vector2, at: Vector2, margin: float) -> Variant:
	var off := at - c
	if absf(off.x) <= half.x and absf(off.y) <= half.y:
		return null
	var hx := maxf(half.x - margin, 1.0)
	var hy := maxf(half.y - margin, 1.0)
	var k := minf(hx / maxf(absf(off.x), 0.001), hy / maxf(absf(off.y), 0.001))
	return c + off * minf(k, 1.0)


static func _player(ctx: SkillContext) -> Player:
	if ctx == null or not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree():
		return null
	return ctx.player
