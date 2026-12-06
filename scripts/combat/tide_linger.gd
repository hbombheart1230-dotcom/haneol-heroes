class_name TideLinger
extends Node2D
## 돌아선 물살 (명량 3국면, BossMarkData.linger): 물살 띠가 터진 뒤 그 자리에 잠깐 남는 물결.
## 영웅에게는 더 피해가 없다. 띠를 놓은 우두머리가 들어오면 owner_reel초 휘청하고 물살은 사라진다 (BossReel).
## 그림은 붓 물결(InkPaint.WAVE) 두 줄, 물빛 — 붉은 인주는 예고 전용이라 쓰지 않는다.

var source: Enemy
var dir: Vector2 = Vector2.RIGHT
var length: float = 1400.0
var width: float = 110.0
var reel_time: float = 0.0
var color: Color = Color(0.42, 0.62, 0.72, 0.42)
var life: float = 0.0
var left: float = 0.0
## 우두머리를 휘청이게 했나 (시험·보고).
var reeled: bool = false


static func spawn(parent: Node, m: BossMark) -> TideLinger:
	var t := TideLinger.new()
	t.source = m.source
	t.dir = m.dir
	t.length = m.band_len()
	t.width = m.data.band_width
	t.reel_time = m.data.owner_reel
	t.color = m.data.linger_color
	t.life = m.data.linger
	t.left = m.data.linger
	parent.add_child(t)
	parent.move_child(t, 0)
	t.global_position = m.global_position
	return t


## margin: 몸 반지름만큼 넓혀 본다 (몸이 반쯤 걸쳐도 물살 안).
func contains(p: Vector2, margin: float = 0.0) -> bool:
	var off := p - global_position
	return absf(off.dot(dir)) <= length * 0.5 + margin and absf(off.dot(dir.orthogonal())) <= width * 0.5 + margin


func _physics_process(delta: float) -> void:
	left -= delta
	if left <= 0.0:
		queue_free()
		return
	if reel_time > 0.0 and is_instance_valid(source) and contains(source.global_position, source.body_radius * 0.5):
		reeled = BossReel.reel(source, reel_time)
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := clampf(left / maxf(life, 0.01), 0.0, 1.0)
	var c := Color(color, color.a * minf(k * 3.0, 1.0))  # 끝 1/3에서 옅어진다
	var h := dir * length * 0.5
	var side := dir.orthogonal() * width * 0.22
	_wave(-h + side, h + side, width * 0.5, c)
	_wave(h - side, -h - side, width * 0.5, c)


## 붓 물결 그림 한 장을 a→b로 늘여 (두께 thick).
func _wave(a: Vector2, b: Vector2, thick: float, c: Color) -> void:
	var d := b - a
	if c.a <= 0.0 or d.length() < 0.5:
		return
	draw_set_transform(a, d.angle(), Vector2.ONE)
	draw_texture_rect(InkPaint.WAVE, Rect2(0.0, -thick * 0.5, d.length(), thick), false, c)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
