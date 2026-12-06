class_name DeflectCue
extends RefCounted
## 튕겨내기가 보이게 (조사 12-07, 사용자 "잘 모르겠어 안보여" — 방안 견본, 사용자가 고르기 전엔 데이터가 모두 꺼짐).
## A 튕기는 순간: 탄 자리에 금·먹 붓 터짐 + 짧은 멈칫 + 소리. B 되날아가는 획: 지나온 자리에 금 꼬리 (ArrowDeflect._draw).
## C 맞을 때: 멈칫·흔들림·큰 타격 그림, 판에서 처음 튕겼을 때 한 번만 '튕겨내기' 글.
## 수치·그림은 ArrowDeflectData (붓 그림만, 빨강 없음, 글은 우리말).

## 판마다 처음 한 번 (판이 바뀌면 ArrowDeflect.reset이 지움).
static var label_shown: bool = false


## A: 튕긴 순간 (ArrowDeflect.spawn).
static func on_deflect(d: ArrowDeflectData, ctx: SkillContext, at: Vector2, dir: Vector2) -> void:
	if d.cue_vfx:
		Feedback.vfx_burst(d.cue_vfx, at, dir, d.cue_level)
	if d.cue_sfx != &"" and Feedback.instance:
		Feedback.instance.play(d.cue_sfx, 0.0, d.cue_pitch)
	var p: Player = ctx.player if ctx and is_instance_valid(ctx.player) else null
	if d.cue_stop > 0.0 and p and p.is_inside_tree():
		GameTime.stop(p.get_tree(), d.cue_stop, 0.05, 0.0, true)
	if d.first_label != "" and not label_shown and p and ctx.fx:
		label_shown = true
		ctx.fx.add_label(p.global_position + Vector2(0, -d.label_lift), d.first_label, d.color, d.label_size, d.label_dur)


## C: 쏜 적이 맞은 순간 (ArrowDeflect._hit, 피해 뒤).
static func on_hit(d: ArrowDeflectData, ctx: SkillContext, en: Enemy) -> void:
	var p: Player = ctx.player if ctx and is_instance_valid(ctx.player) else null
	if d.hit_stop > 0.0 and p and p.is_inside_tree():
		GameTime.stop(p.get_tree(), d.hit_stop, 0.05, 0.0, true)
	if d.hit_shake > 0.0 and ctx and p:
		ctx.shake(d.hit_shake)
	if d.hit_big_vfx and is_instance_valid(en):
		Feedback.vfx_burst(d.hit_big_vfx, en.global_position, Vector2.UP, 0)


## B: 지나온 자리 기록 (틱마다, 꼬리 점 수만큼). pts는 세계 좌표.
static func push_trail(d: ArrowDeflectData, pts: PackedVector2Array, at: Vector2) -> PackedVector2Array:
	if d.trail_points <= 0:
		return pts
	pts.append(at)
	while pts.size() > d.trail_points:
		pts.remove_at(0)
	return pts


## B: 꼬리 그리기 (노드 기준 좌표로, 뒤로 갈수록 가늘고 옅게). 붓 획 그림을 마디마다 늘여 그린다.
static func draw_trail(n: Node2D, d: ArrowDeflectData, tex: Texture2D, pts: PackedVector2Array, alpha: float) -> void:
	if d.trail_points <= 0 or pts.size() < 2 or tex == null:
		return
	var m := pts.size()
	for i in range(m - 1):
		var a := n.to_local(pts[i])
		var b := n.to_local(pts[i + 1])
		var seg := b - a
		if seg.length_squared() < 1.0:
			continue
		var k := float(i + 1) / m  # 0(꼬리 끝)~1(머리)
		var w := d.width * d.trail_width_k * k
		n.draw_set_transform(a, seg.angle(), Vector2.ONE)
		n.draw_texture_rect(tex, Rect2(0, -w * 0.5, seg.length() + 2.0, w), false,
			Color(d.trail_color, d.trail_color.a * k * alpha))
	n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
