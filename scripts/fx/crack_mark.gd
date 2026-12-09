class_name CrackMark
extends Node2D
## 땅굴 들어감·솟음 자리의 땅 갈라짐 (12-09 Codex: 땅굴 = 또렷한 금 한 가지): 가운데서 뻗는 꺾인 먹 금 몇 줄, 흙먼지 없음.
## 붓 결 그림(InkPaint.STROKE)만, 빨강 없음. life초 동안 그대로 있다가 끝 반에서 흐려진다.

const COLOR := Color(0.1, 0.07, 0.05, 0.9)

var radius := 60.0
var life := 0.9
var seed_i := 0
## 0이 아니면 별 금 대신 여기(제 자리 기준)까지 뻗은 긴 금 한 줄 (땅굴이 지나간 길).
var line_to := Vector2.ZERO
var _t := 0.0


static func spawn(parent: Node, at: Vector2, radius_px: float = 60.0, life_s: float = 0.9) -> CrackMark:
	if parent == null:
		return null
	var c := CrackMark.new()
	c.radius = radius_px
	c.life = life_s
	c.seed_i = int(at.x * 7.0 + at.y * 13.0)
	c.top_level = true
	c.global_position = at
	parent.add_child(c)
	parent.move_child(c, 0)  # 같은 층 맨 앞 = 적 몸 아래, 바닥 위 (z -1은 바닥 아래로 들어가 안 보였다)
	return c


## from에서 to까지 땅굴이 지나간 긴 금 (솟은 뒤 life초 남음).
static func line(parent: Node, from: Vector2, to: Vector2, life_s: float = 1.4) -> CrackMark:
	var c := spawn(parent, from, 0.0, life_s)
	if c:
		c.line_to = to - from
	return c


## 꺾인 긴 금을 ci에 그린다 (a→b, 30px마다 좌우로 꺾임, 가운데가 굵음). EnemyLeap이 땅 밑에서 가는 동안도 쓴다.
static func draw_line_on(ci: CanvasItem, a: Vector2, b: Vector2, alpha: float, seed_v: int) -> void:
	var d := b - a
	var n := maxi(int(d.length() / 30.0), 1)
	var side := d.orthogonal().normalized()
	var prev := a
	for i in range(1, n + 1):
		var k := float(i) / n
		var p := a + d * k + (side * (7.0 if (i + seed_v) % 2 == 0 else -7.0) if i < n else Vector2.ZERO)
		var seg := p - prev
		var w := 12.0 * (0.55 + 0.45 * sin(PI * k))
		ci.draw_set_transform(prev, seg.angle(), Vector2.ONE)
		ci.draw_texture_rect(InkPaint.STROKE, Rect2(0.0, -w * 0.5, seg.length() * 1.12, w), false, Color(COLOR, alpha))
		prev = p
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var a := COLOR.a * clampf(2.0 - 2.0 * _t / maxf(life, 0.001), 0.0, 1.0)
	if line_to != Vector2.ZERO:
		draw_line_on(self, Vector2.ZERO, line_to, a, seed_i)
		return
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
