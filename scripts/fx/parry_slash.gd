class_name ParrySlash
extends Node2D
## 반격 한칼 칼자국: 가장 앞에 그리는 가늘고 긴 흰 칼날 모양 (뾰족한 두 끝, 가운데가 굵음). 사라지는 시간은 실제 시간
## (히트스톱 중에도 같은 속도). 폭발 그림(결, 고리)보다 위에 놓여 큰 연출에 가리지 않는다.

var a: Vector2
var b: Vector2
var width: float = 60.0
var life: float = 0.5
var color: Color = Color.WHITE
var _t: float = 0.0


static func spawn(parent: Node, from: Vector2, to: Vector2, w: float, time: float, col: Color) -> ParrySlash:
	var s := ParrySlash.new()
	s.a = from
	s.b = to
	s.width = w
	s.life = maxf(time, 0.05)
	s.color = col
	s.z_index = 100
	parent.add_child(s)
	return s


func _process(delta: float) -> void:
	_t += delta / maxf(Engine.time_scale, 0.05)
	if _t >= life:
		queue_free()
		return
	queue_redraw()


## 처음엔 굵게 확 펼쳐지고 (앞 15%) 뒤로 가늘어지며 옅어진다.
func _draw() -> void:
	var k := _t / life
	var grow := clampf(k / 0.15, 0.0, 1.0)
	var fade := 1.0 - clampf((k - 0.15) / 0.85, 0.0, 1.0)
	var along := (b - a)
	var n := along.orthogonal().normalized()
	var w := width * 0.5 * grow * (0.4 + 0.6 * fade)
	var mid := a.lerp(b, 0.5)
	var pts := PackedVector2Array([a, mid + n * w, b, mid - n * w])
	draw_colored_polygon(pts, Color(color, color.a * fade))
	draw_line(a, b, Color(1, 1, 1, fade), maxf(w * 0.18, 2.0))
