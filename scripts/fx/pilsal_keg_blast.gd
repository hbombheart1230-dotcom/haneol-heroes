class_name PilsalKegBlast
extends Node2D
## 화약통이 터지는 그림 (12-17 소다 필살 답 화약통, 12-21 광폭 도화선 폭발도): Codex image_gen 터짐 한 장을 time초에 커지며 걷는다
## + 화면 흔들림. 그리기 호출 하나.

var art: Texture2D
var px: float = 300.0
var time: float = 0.5
var _t := 0.0


static func play(host: Node, at: Vector2, data: PilsalAnswerData) -> void:
	play_art(host, at, data.blast_art, data.blast_px, data.blast_time, 0.55)


## 터짐 한 장 (px = 다 커졌을 때 한 변, time초, trauma = 화면 흔들림). 시뮬(GameTime.clock)에서는 그리지 않는다.
static func play_art(host: Node, at: Vector2, tex: Texture2D, size_px: float, secs: float, trauma: float) -> PilsalKegBlast:
	if GameTime.clock.is_valid() or host == null or tex == null:
		return null
	var b := PilsalKegBlast.new()
	b.art = tex
	b.px = size_px
	b.time = secs
	b.z_as_relative = false
	b.z_index = 19  # 맞음 섬광(20) 바로 아래, 몸 위
	host.add_child(b)
	b.global_position = at
	if Feedback.instance and trauma > 0.0:
		Feedback.instance.add_trauma(trauma)
	return b


func _process(delta: float) -> void:
	_t += delta
	if _t >= time:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := clampf(_t / maxf(time, 0.01), 0.0, 1.0)
	var s := px * lerpf(0.55, 1.15, ease(k, 0.35))
	draw_texture_rect(art, Rect2(Vector2(-s * 0.5, -s * 0.6), Vector2(s, s)), false, Color(1, 1, 1, 1.0 - ease(k, 2.2)))
