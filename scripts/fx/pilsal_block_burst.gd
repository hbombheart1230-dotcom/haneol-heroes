class_name PilsalBlockBurst
extends Node2D
## 시마즈 돌진 받아침 그림 (12-20, PilsalCounterAnswer.blocked): Codex image_gen 한 장 — 막힌 어깨 앞 먹 벽 + 갑판 널 부채꼴.
## 가운데(맞닿은 점)는 비워 두 몸이 보이게 (12-20 Codex). 널이 튀는 쪽(그림 위)을 우두머리 → 영웅 쪽으로 돌려, block_time초에 한 박자로 커지며 걷힌다 (사임당 틀: 겹 하나·박자 하나). 그리기 호출 하나.

var d: PilsalAnswerData
var _t := 0.0


static func play(host: Node, at: Vector2, dir: Vector2, data: PilsalAnswerData) -> void:
	if GameTime.clock.is_valid() or host == null or data == null or data.block_art == null:
		return
	var b := PilsalBlockBurst.new()
	b.d = data
	b.z_as_relative = false
	b.z_index = 19  # 맞음 섬광(20) 바로 아래, 몸 위 (소다 화약통 터짐과 같은 층)
	host.add_child(b)
	b.global_position = at
	b.rotation = dir.angle() + PI * 0.5


func _process(delta: float) -> void:
	_t += delta
	if _t >= d.block_time:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := clampf(_t / maxf(d.block_time, 0.01), 0.0, 1.0)
	var s := d.block_px * lerpf(0.6, 1.1, ease(k, 0.3))
	draw_texture_rect(d.block_art, Rect2(Vector2(-s * 0.5, -s * 0.62), Vector2(s, s)), false, Color(1, 1, 1, 0.9 * (1.0 - ease(k, 2.4))))
