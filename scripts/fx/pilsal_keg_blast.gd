class_name PilsalKegBlast
extends Node2D
## 답 물체가 터지는 그림 (12-17 소다 화약통): Codex image_gen 터짐 한 장을 blast_time초에 커지며 걷는다 + 화면 흔들림. 그리기 호출 하나.

var d: PilsalAnswerData
var _t := 0.0


static func play(host: Node, at: Vector2, data: PilsalAnswerData) -> void:
	if GameTime.clock.is_valid() or host == null:
		return
	var b := PilsalKegBlast.new()
	b.d = data
	b.z_as_relative = false
	b.z_index = 19  # 맞음 섬광(20) 바로 아래, 몸 위
	host.add_child(b)
	b.global_position = at
	if Feedback.instance:
		Feedback.instance.add_trauma(0.55)


func _process(delta: float) -> void:
	_t += delta
	if _t >= d.blast_time:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := clampf(_t / maxf(d.blast_time, 0.01), 0.0, 1.0)
	var s := d.blast_px * lerpf(0.55, 1.15, ease(k, 0.35))
	draw_texture_rect(d.blast_art, Rect2(Vector2(-s * 0.5, -s * 0.6), Vector2(s, s)), false, Color(1, 1, 1, 1.0 - ease(k, 2.2)))
