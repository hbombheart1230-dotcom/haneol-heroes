class_name YiSwingStroke
extends RefCounted
## 순신 칼질 획 — 사임당 방식 시제품 (12-18 메인 '근본부터', 칼바람 하나): 획이 칼질 박자를 따라 그 시간 동안 그어지고,
## 판정 순간 가장 굵고 진하며, 칼이 빠지면 끝이 가늘어지며 마른다. 먹 선 먼저, 물빛 번짐이 뒤따름 (사임당 '먹 선 → 색').
## 판정·피해는 BladeStormSkill 그대로 (그림만). 켜짐 = 스위치 '순신 효과' 사임당식.


## 칼바람 칼질 내내: 몸 번쩍임(blink_step)마다 그 칼 쪽(BladeStormFx.body와 같은 왼 → 오른 → 가운데)을 가로지르는 획,
## 마지막 큰 칼은 판정 순간이 획 가운데가 되게 final_draw × peak_at초 먼저 그어지기 시작.
static func kalbaram(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, total: float) -> void:
	var f := YiFinisherFrame.get_default()
	var m := s.look.body_motion if s.look else null
	if f.swing_ink == null or ctx.player == null:
		return
	var step := m.blink_step if m and m.blink_step > 0.0 else 0.16
	var half := deg_to_rad(s.cone_deg) * 0.35
	var lv := s.vfx_level
	var n := maxi(floori(total / step), 1)
	for k in n:
		var d := dir.rotated([-half, half, 0.0][k % 3])
		_later(ctx, k * step, func() -> void:
			_pair(ctx, f, center + d * s.radius * f.swing_ahead_k, d, s.radius * f.swing_reach_k, f.swing_deg, step, lv, k % 2 == 1))
	var fd := f.final_draw
	_later(ctx, maxf(total - fd * f.swing_ink.peak_at, 0.0), func() -> void:
		_pair(ctx, f, center + dir * s.radius * f.swing_ahead_k, dir, s.radius * 0.6, s.cone_deg * f.final_deg_k, fd, lv, n % 2 == 1,
			f.final_width_k))


## 끝 해일: 해일이 가는 동안 그 길을 따라, 끝으로 가늘어지는 먹 선 + 번짐.
static func wave(ctx: SkillContext, a: Vector2, b: Vector2, draw: float, lv: int) -> void:
	var f := YiFinisherFrame.get_default()
	if f.swing_ink == null:
		return
	BrushArcFx.spawn_line(ctx, f.swing_ink, a, b, draw, lv)
	_later(ctx, f.wash_delay, func() -> void: BrushArcFx.spawn_line(ctx, f.swing_wash, a, b, draw, lv))


static func _pair(ctx: SkillContext, f: YiFinisherFrame, at: Vector2, d: Vector2, reach: float, deg: float, draw: float,
		lv: int, flip: bool, wk := 1.0) -> void:
	_arc(ctx, f.swing_ink, at, d, reach, deg, draw, lv, flip, wk)
	_later(ctx, f.wash_delay, func() -> void: _arc(ctx, f.swing_wash, at, d, reach, deg, draw, lv, flip, wk))


static func _arc(ctx: SkillContext, data: BrushStrokeData, at: Vector2, d: Vector2, reach: float, deg: float, draw: float,
		lv: int, flip: bool, wk := 1.0) -> void:
	if data == null or not is_instance_valid(ctx.player):
		return
	var fx := BrushArcFx.spawn(ctx, data, at, d, reach, deg, draw, lv)
	if fx:
		fx.width_k = wk
		if flip:
			fx.side = -fx.side


static func _later(ctx: SkillContext, delay: float, fn: Callable) -> void:
	if delay <= 0.0:
		fn.call()
	elif is_instance_valid(ctx.player):
		TickDelay.after(ctx.player, delay, fn)
