class_name StarThread
extends RefCounted
## 성좌진 변형의 두 재료 (32, 메인 12-26: 별 그림 없이 먹 선과 하얀 빛만): 점에서 점으로 그은 먹 붓 선, 그리고 작은 흰 빛점.
## 선이 몇이든 그리기 한 번, 빛점이 몇이든 한 번. 빛은 가산 그림판(light)에.

const LINE := preload("res://assets/vfx/brush_line.png")
const INK := Color(0.055, 0.04, 0.032, 0.95)
const WHITE := Color(1.0, 0.99, 0.94)
const HALO := Color(1.0, 0.84, 0.45)

static var _glow: GradientTexture2D
var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _uvs := PackedVector2Array()
var _idx := PackedInt32Array()


## 빛만 그리는 그림판: c의 자식, 가산.
static func light(c: Node2D, paint: Callable) -> Node2D:
	var n := Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	n.material = m
	n.draw.connect(paint.bind(n))
	c.add_child(n)
	return n


## 가운데만 희고 둘레로 스러지는 빛.
static func glow() -> Texture2D:
	if _glow == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.18, 0.4, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
		_glow = GradientTexture2D.new()
		_glow.gradient = g
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 64
		_glow.height = 64
	return _glow


## 길 하나를 붓 한 획으로: 양 끝은 가늘고 가운데가 굵다.
func line(way: PackedVector2Array, px: float, c: Color) -> void:
	if way.size() < 2 or c.a <= 0.0 or px <= 0.0:
		return
	for k in way.size():
		var f := float(k) / (way.size() - 1)
		var side := (way[mini(k + 1, way.size() - 1)] - way[maxi(k - 1, 0)]).orthogonal().normalized() * px * 0.5
		var n := _pts.size()
		_pts.append_array([way[k] - side, way[k] + side])
		_cols.append_array([c, c])
		_uvs.append_array([Vector2(f, 0), Vector2(f, 1)])
		if k > 0:
			_idx.append_array([n - 2, n - 1, n, n - 1, n + 1, n])


## 빛점 하나: 흰 심 px + 그 둘레 옅은 금빛.
func dot(at: Vector2, px: float, a: float) -> void:
	for ring: Array in [[px * 4.2, Color(HALO, 0.4 * a)], [px * 2.2, Color(WHITE, a)]]:
		var h: float = ring[0] * 0.5
		var n := _pts.size()
		_pts.append_array([at + Vector2(-h, -h), at + Vector2(h, -h), at + Vector2(h, h), at + Vector2(-h, h)])
		_cols.append_array([ring[1], ring[1], ring[1], ring[1]])
		_uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		_idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])


func flush(c: CanvasItem, tex: Texture2D) -> void:
	if not _idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _idx, _pts, _cols, _uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
