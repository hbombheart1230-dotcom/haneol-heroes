class_name CrackMark
extends Node2D
## 땅굴 들어감·솟음 자리의 땅 갈라짐 (12-09 Codex: 땅굴 = 또렷한 금 한 가지): 가운데서 뻗는 꺾인 먹 금 몇 줄, 흙먼지 없음.
## 붓 결 그림(InkPaint.STROKE)만, 빨강 없음. life초 동안 그대로 있다가 끝 반에서 흐려진다.

const COLOR := Color(0.1, 0.07, 0.05, 0.9)

var radius := 60.0
var life := 0.9
var seed_i := 0
var _t := 0.0


static func spawn(parent: Node, at: Vector2, radius_px: float = 60.0, life_s: float = 0.9) -> CrackMark:
	if parent == null:
		return null
	var c := CrackMark.new()
	c.radius = radius_px
	c.life = life_s
	c.seed_i = int(at.x * 7.0 + at.y * 13.0)
	c.top_level = true
	c.z_index = -1
	c.global_position = at
	parent.add_child(c)
	return c


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var a := COLOR.a * clampf(2.0 - 2.0 * _t / maxf(life, 0.001), 0.0, 1.0)
	var grow := minf(_t / 0.08, 1.0)  # 순간 쩍 갈라짐
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	for i in 5:
		var ang := TAU * float(i) / 5.0 + rng.randf_range(-0.4, 0.4)
		var p := Vector2.ZERO
		var len := radius * rng.randf_range(0.6, 1.0) * grow
		for j in 3:  # 꺾이며 뻗는 금 세 마디, 끝으로 갈수록 가늘게
			var seg := Vector2.RIGHT.rotated(ang + rng.randf_range(-0.5, 0.5)) * len / 3.0
			seg.y *= 0.55  # 바닥에 납작하게
			var w := 11.0 - 3.0 * j
			draw_set_transform(p, seg.angle(), Vector2.ONE)
			draw_texture_rect(InkPaint.STROKE, Rect2(0.0, -w * 0.5, seg.length() * 1.1, w), false, Color(COLOR, a))
			p += seg
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
