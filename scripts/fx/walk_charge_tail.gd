class_name WalkChargeTail
extends Node2D
## 걸음 기운 표시 (사용자 B안 붓 획 꼬리, 글자 없음): 몸 뒤로 걸어온 쪽에 먹 붓 획이 자라고, 가득 차면 끝이 한지색 비백으로 빛난다.
## PlayerGroundFx 아래(영웅 몸 아래 칸)에 붙는다. 기운은 SkillCaster.dash_auto.walk (WalkCharge)에서 읽는다.

var player: Player
var _t := 0.0


func _walk() -> WalkCharge:
	var c := player.get_node_or_null("SkillCaster") as SkillCaster if player else null
	return c.dash_auto.walk if c and c.dash_auto else null


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var w := _walk()
	if w == null or not w.data.enabled or not w.data.show_tail or w.k <= 0.01 or player.is_dashing():
		return
	var d := w.data
	var foot := player.global_position - global_position + Vector2(0, player.body_radius * d.foot_down)
	var len := lerpf(d.tail_len.x, d.tail_len.y, w.k)
	var wid := lerpf(d.tail_width.x, d.tail_width.y, w.k)
	var a := foot - w.dir * 8.0
	var b := a - w.dir * len
	draw_line(a, b, d.ink, wid)
	draw_circle(b, wid * 0.5, d.ink)
	if w.full():  # 끝이 한지색 비백 (가득)
		draw_line(a, a.lerp(b, 0.35), Color(d.glow, d.glow.a * (0.75 + 0.25 * sin(_t * 10.0))), wid * 0.45)
