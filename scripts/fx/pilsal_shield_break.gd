class_name PilsalShieldBreak
extends Node2D
## 필살을 막은 순간 (PilsalResult): 맞은 쪽 앞에 영웅 색의 굵은 붓 획 하나가 가로막아 서고 (먹 테) → 부딪힌 자리에서 먹 금이 가고 →
## 다섯 조각으로 깨져 튕겨 나간다. 모두 0.5초. 붓 그림 (InkPaint.CRESCENT·EDGE)뿐, 그리기 2번. +x = 맞은 쪽 (획이 그쪽으로 부푼다).

const SIZE := Vector2(148, 250)  # 깊이 · 가로지르는 길이
const EDGE_PX := 9.0
const INK := Color(0.09, 0.08, 0.1, 0.97)
const CRACK := 0.05  # 금이 가기 시작하는 때, 다 가는 때 = 깨지는 때
const BREAK := 0.15
const LIFE := 0.5
const PIECES := 5
const DEEP := 5  # 금 한 줄의 꺾임 수
const JAG: Array[float] = [0.34, -0.28, 0.12, -0.4, 0.3, -0.1, 0.42]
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


## 조각 사이의 깨진 금 (순수): j번째 금의 높이 몫 (0~1), 깊이 u (0~1)를 따라 들쭉날쭉. 맨 위·맨 아래는 곧다 (그림 끝).
static func cut(j: int, u: int) -> float:
	var base := float(j) / PIECES
	return base if j <= 0 or j >= PIECES else base + JAG[(j * 3 + u * 2) % JAG.size()] / PIECES


## 획 다섯 조각을 한 번에 (삼각형 묶음 하나): 먹 테 → 영웅 색. 조각은 깨진 금을 따라 갈라진다.
func _draw() -> void:
	var grow := lerpf(0.55, 1.0, clampf(_t / 0.05, 0.0, 1.0))
	var g := clampf((_t - BREAK) / (LIFE - BREAK), 0.0, 1.0)
	var go := 1.0 - (1.0 - g) * (1.0 - g)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	for pass_i in 2:
		var s := (SIZE + (Vector2.ONE * EDGE_PX * 2.0 if pass_i == 0 else Vector2.ZERO)) * grow
		var col := Color(INK if pass_i == 0 else color, 1.0 - g * g)
		for i in PIECES:
			var at := piece(i, go)
			var mid := Vector2(0, ((i + 0.5) / PIECES - 0.5) * s.y)
			for u in DEEP:
				var quad: Array[Vector2] = [Vector2(float(u) / DEEP, cut(i, u)), Vector2(float(u + 1) / DEEP, cut(i, u + 1)),
					Vector2(float(u + 1) / DEEP, cut(i + 1, u + 1)), Vector2(float(u) / DEEP, cut(i + 1, u))]
				for v: int in [0, 1, 2, 0, 2, 3]:
					uvs.append(quad[v])
					pts.append(((quad[v] - Vector2(0.5, 0.5)) * s - mid).rotated(at.z) + mid + Vector2(at.x, at.y))
					cols.append(col)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array(range(pts.size())), pts, cols, uvs,
		PackedInt32Array(), PackedFloat32Array(), InkPaint.CRESCENT.get_rid())
	var k := clampf((_t - CRACK) / (BREAK - CRACK), 0.0, 1.0)
	if k > 0.0 and g < 0.35:
		var hit := Vector2(SIZE.x * 0.46, 0.0)
		for l in LINES:
			InkPaint.along(self, InkPaint.EDGE, hit, hit + Vector2.LEFT.rotated(l.x) * l.y * k, 9.0, Color(INK, 1.0 - g / 0.35))
