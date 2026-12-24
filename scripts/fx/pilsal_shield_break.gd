class_name PilsalShieldBreak
extends Node2D
## 필살을 막은 순간 (PilsalResult): 맞은 쪽 앞에 영웅 색의 굵은 붓 획 하나가 가로막아 서고 (먹 테) → 부딪힌 자리에서 먹 금이 가고 →
## 다섯 조각으로 깨져 튕겨 나간다. 모두 0.5초. 붓 그림 (InkPaint.CRESCENT·EDGE)뿐, 그리기 3번 안. +x = 맞은 쪽 (획이 그쪽으로 부푼다).

const SIZE := Vector2(148, 250)  # 깊이 · 가로지르는 길이
const EDGE_PX := 9.0
const INK := Color(0.09, 0.08, 0.1, 0.97)
const CRACK := 0.05  # 금이 가기 시작하는 때, 다 가는 때 = 깨지는 때
const BREAK := 0.15
const LIFE := 0.5
const PIECES := 5
const LINES: Array[Vector2] = [Vector2(-0.95, 108), Vector2(-0.45, 92), Vector2(0.05, 74), Vector2(0.5, 96), Vector2(1.0, 104)]  # 금: 쪽 (안쪽으로 꺾인 각) · 길이

var color := Color(0.5, 0.6, 0.7)
var _t := 0.0


static func play(p: Player, side: Vector2) -> PilsalShieldBreak:
	if p == null or GameTime.clock.is_valid():
		return null
	var s := PilsalShieldBreak.new()
	if p.hero and p.hero.kit and p.hero.kit.charge:
		s.color = Color(p.hero.kit.charge.fx_color, 1.0)  # 그 영웅 기술의 색
	var dir := side.normalized() if side.length_squared() > 0.001 else Vector2.UP
	s.position = Vector2(0, -46) + dir * 40.0
	s.rotation = dir.angle()
	s.z_index = 8
	p.add_child(s)
	return s


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()


## 조각 i의 자리 (순수): 깨진 뒤 g (0~1)만큼 맞은 쪽 앞으로 튕기며 옆으로 벌어진다. x·y 자리, z 돈 각.
static func piece(i: int, g: float) -> Vector3:
	var v := (float(i) + 0.5) / PIECES * 2.0 - 1.0
	return Vector3(g * (96.0 - 40.0 * absf(v)), v * g * 92.0, v * g * 1.3 + (0.35 if i % 2 == 0 else -0.35) * g)


func _draw() -> void:
	var grow := lerpf(0.55, 1.0, clampf(_t / 0.05, 0.0, 1.0))
	var g := clampf((_t - BREAK) / (LIFE - BREAK), 0.0, 1.0)
	var go := 1.0 - (1.0 - g) * (1.0 - g)
	var a := 1.0 - g * g
	var ts := InkPaint.CRESCENT.get_size()
	for pass_i in 2:  # 먹 테 → 영웅 색
		var s := (SIZE + (Vector2.ONE * EDGE_PX * 2.0 if pass_i == 0 else Vector2.ZERO)) * grow
		var col := Color(INK if pass_i == 0 else color, a)
		for i in PIECES:
			var at := piece(i, go)
			var h := s.y / PIECES
			var mid := -s.y * 0.5 + h * (i + 0.5)
			draw_set_transform(Vector2(at.x, at.y + mid), at.z, Vector2.ONE)
			draw_texture_rect_region(InkPaint.CRESCENT, Rect2(-s.x * 0.5, -h * 0.5, s.x, h), Rect2(0, ts.y * i / PIECES, ts.x, ts.y / PIECES), col)
	draw_set_transform(Vector2.ZERO)
	var k := clampf((_t - CRACK) / (BREAK - CRACK), 0.0, 1.0)
	if k > 0.0 and g < 0.35:
		var hit := Vector2(SIZE.x * 0.46, 0.0)
		for l in LINES:
			InkPaint.along(self, InkPaint.EDGE, hit, hit + Vector2.LEFT.rotated(l.x) * l.y * k, 9.0, Color(INK, 1.0 - g / 0.35))
