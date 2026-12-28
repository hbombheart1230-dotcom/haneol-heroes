class_name BossFlagPrompt
extends Node2D
## '깃발을 꺾어라' 알림 (BossFlag.on_plant): 화면 가운데 위쪽 큰 붓글씨가 커졌다 가라앉으며 사라진다 + 소리 한 번.
## 붓 글자·먹 번짐만 (새 도형 없음), 한지빛 — 빨강·금빛 안 씀. 시뮬(GameTime.clock)에서는 만들지 않는다.

var data: BossFlagData
var full := true
var _t := 0.0


static func show_for(b: Enemy, d: BossFlagData, big: bool) -> void:
	var fb := Feedback.instance
	if fb:
		fb.play(d.prompt_sound, 0.0)
	if GameTime.clock.is_valid() or b == null or not b.is_inside_tree():
		return
	var layer := CanvasLayer.new()
	layer.layer = 4
	var v := BossFlagPrompt.new()
	v.data = d
	v.full = big
	v.add_to_group(BigBeatCueView.GROUP)  # 결과 화면으로 멈출 때 함께 걷힌다
	layer.add_child(v)
	var host: Node = b.get_tree().current_scene if b.get_tree().current_scene else b.get_tree().root
	host.add_child(layer)


func life() -> float:
	return data.prompt_time if full else data.prompt_short_time


func _process(delta: float) -> void:
	_t += delta / maxf(Engine.time_scale, 0.001)
	if _t >= life():
		get_parent().queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var vp := get_viewport_rect().size
	var t := _t / life()
	var a := clampf(t / data.prompt_fade_in, 0.0, 1.0) * clampf((1.0 - t) / data.prompt_fade_out, 0.0, 1.0)
	var base := data.prompt_px if full else data.prompt_short_px
	var px := int(base * (1.0 + data.prompt_pop * maxf(0.0, 1.0 - t * data.prompt_pop_speed)))
	px = base if px < base + data.prompt_pop_min_px else base + data.prompt_pop_step_px  # 크기 두 개만 (글자 그림 캐시, BigBeatCueView와 같음)
	var y := vp.y * data.prompt_y
	if full:
		InkPaint.wash_rect(self, BigBeatCueView.plate_rect(vp, y, px, 1, BigBeatCueView.wide_of(Loc.t(data.prompt_text), px)), Color(0.02, 0.02, 0.04, 0.8 * a))  # 글 뒤 먹 번짐
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(0, y), Loc.t(data.prompt_text), px, Color(data.prompt_color, a), vp.x,
		Color(UiStyle.INK, 0.95 * a), data.prompt_outline if full else data.prompt_outline_short)
