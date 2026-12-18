class_name PaintStampFx
extends Node2D
## 붓 그림 한 장이 칠해진다 (사임당 틀 정점, 12-18): draw초 동안 ink_stroke 셰이더로 그어 내고 → 머묾 → 마름.
## 사임당 풀벌레처럼 '다 만든 그림이 찍히지' 않고 그어지는 게 보이게 (StrokeRevealData draw_on 0.08 대신 0.2초대).

var tex: Texture2D
var size := Vector2(190, 150)
var draw_t := 0.22
var hold := 0.2
var dry := 0.35
var _t := 0.0


## delay초 뒤 at에 dir 쪽으로 (판정 정점 시각에 맞춰). 반환 없음 (TickDelay).
static func later(ctx: SkillContext, d: BrushStrokeData, at: Vector2, p_dir: Vector2, delay: float, k: float = 1.0) -> void:
	if d == null or d.splash_tex == null or ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return
	var go := func() -> void:
		if not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree():
			return
		var fx := PaintStampFx.new()
		fx.tex = d.splash_tex
		fx.size = d.splash_size * k
		fx.draw_t = d.splash_draw
		fx.hold = d.splash_hold
		fx.dry = d.splash_dry
		fx._t = d.splash_draw * d.splash_start  # 정점 멈춤 동안에도 반쯤 칠해진 붓 터짐이 보이게
		fx.rotation = p_dir.angle()
		fx.z_index = 5
		ctx.add_to_world(fx, at)
		StrokeReveal.attach(fx, Vector2.RIGHT)
		fx._process(0.0)
	if delay <= 0.0:
		go.call()
	else:
		TickDelay.after(ctx.player, delay, go)


func life() -> float:
	return draw_t + hold + dry


func _process(delta: float) -> void:
	_t += delta
	var m := material as ShaderMaterial
	if m:
		m.set_shader_parameter("reveal", StrokeReveal.progress(_t, draw_t))
		m.set_shader_parameter("erode", clampf((_t - draw_t - hold) / maxf(dry, 0.001), 0.0, 1.0))
	if _t >= life():
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(tex, Rect2(-size * 0.5, size), false)
