class_name PilsalShieldBreak
extends Node2D
## 필살을 막은 순간 (PilsalResult): 맞은 쪽 앞에 큰 붓 방패 (남은 수를 보여 주던 그 방패)가 서고 → 둘로 갈라져 벌어지며 걷힌다. 그림 한 장, 그리기 한 번.

const PX := 210.0
const STAND := 0.14
const LIFE := 0.72

var _t := 0.0
var _tex: Texture2D


static func play(p: Player, side: Vector2) -> PilsalShieldBreak:
	var tex := GuardStrokeData.get_default().icon
	if p == null or tex == null or GameTime.clock.is_valid():
		return null
	var s := PilsalShieldBreak.new()
	s._tex = tex
	s.position = Vector2(0, -48) + side.normalized() * 52.0
	s.z_index = 8
	p.add_child(s)
	return s


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := clampf((_t - STAND) / (LIFE - STAND), 0.0, 1.0)
	var go := 1.0 - pow(1.0 - k, 2.5)
	var s := PX * lerpf(0.7, 1.0, clampf(_t / 0.06, 0.0, 1.0))
	var ts := _tex.get_size()
	for i in 2:
		var w := -1.0 if i == 0 else 1.0
		draw_set_transform(Vector2(w * go * 62.0, go * go * 46.0), w * go * 0.7, Vector2.ONE)
		var box := Rect2(-s * 0.5 if i == 0 else 0.0, -s * 0.5, s * 0.5, s)
		draw_texture_rect_region(_tex, box, Rect2(ts.x * 0.5 * i, 0, ts.x * 0.5, ts.y), Color(1, 1, 1, 1.0 - k * k))
	draw_set_transform(Vector2.ZERO)
