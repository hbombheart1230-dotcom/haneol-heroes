class_name VenomTuftArt
extends RefCounted
## 독풀의 그림 (33, VenomGrass): 잎은 모든 포기가 같은 그물 하나를 나눠 쓰는 MultiMesh 한 번 — 잎마다 다른 자리·키·휨은 셰이더가 씨로 셈한다
## (꼭짓점을 GDScript로 쌓지 않으니 깔리는 틀에 멈칫하지 않는다). 바닥(젖은 땅·갈라진 땅)은 그 노드가 한 번. 그리기 둘.

const SHADER := preload("res://shaders/venom_grass.gdshader")
const LEAVES := 22  ## 포기 하나의 잎 수 (셰이더와 같게)
const ROWS := [[0.0, 0.3], [0.3, 0.5, 0.7, 0.87, 1.0]]  ## 그루터기 · 윗동의 마디
const TEARS := 6

static var _mesh: ArrayMesh


## 잎 스물둘: 꼭짓점 x = 가로 -1..1 + 4 × (잎 번호 × 2 + 윗동), y = 높이.
static func mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var v := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in LEAVES:
		for part in 2:
			for row in ROWS[part].size():
				var k := v.size()
				for s: float in [-1.0, 1.0]:
					v.append(Vector2((i * 2 + part) * 4.0 + s, ROWS[part][row]))
				if row > 0:
					idx.append_array([k - 2, k - 1, k + 1, k - 2, k + 1, k])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = idx
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _mesh


## 그리는 차례: 뒤(위쪽) 포기부터 (순수).
static func back_to_front(tufts: Array[Vector4]) -> Array:
	var order := range(tufts.size())
	order.sort_custom(func(a: int, b: int) -> bool: return tufts[a].y < tufts[b].y)
	return order


## 잎 그리기 한 번.
static func blades(tufts: Array[Vector4], m: ShaderMaterial, reach: float) -> MultiMeshInstance2D:
	var order := back_to_front(tufts)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_custom_data = true
	mm.mesh = mesh()
	mm.instance_count = tufts.size()
	for i in order.size():
		var f := tufts[order[i]]
		mm.set_instance_transform_2d(i, Transform2D(0.0, Vector2(f.x, f.y)))
		mm.set_instance_custom_data(i, Color(order[i] / 255.0, VfxRng.f(), 0.0, 0.0))
	m.set_shader_parameter("blades", true)
	var n := MultiMeshInstance2D.new()
	n.multimesh = mm
	n.material = m
	RenderingServer.canvas_item_set_custom_rect(n.get_canvas_item(), true, Rect2(-reach, -reach, reach * 2.0, reach * 2.0).grow(150.0))  # 셰이더가 키운다
	return n


## 바닥 한 번: 포기마다 젖은 얼룩 (넓게 겹쳐 이어진다) + 낫이 박힌 자리에서 뻗는 갈라짐.
static func ground(c: CanvasItem, tufts: Array[Vector4], foot: float, hit: float) -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for n in tufts.size():
		var o := Vector2(tufts[n].x, tufts[n].y)
		var k := pts.size()
		pts.append(o)
		uvs.append(o)
		cols.append(Color(n / 255.0, 0.0, 0.0, 0.0))
		for i in 12:
			var a := TAU * i / 12.0
			pts.append(o + Vector2(cos(a), sin(a) * 0.8) * foot * (1.35 + 0.2 * sin(i * 2.6 + n)))
			uvs.append(o)
			cols.append(Color(n / 255.0, 0.0, 1.0, 0.0))
			idx.append_array([k, k + 1 + i, k + 1 + (i + 1) % 12])
	for n in TEARS:
		var a := TAU * (n + VfxRng.range_f(-0.3, 0.3)) / TEARS
		var long := hit * VfxRng.range_f(0.55, 1.05)
		var bow := VfxRng.range_f(-0.5, 0.5)
		for i in 7:
			var u := i / 6.0
			var way := Vector2.from_angle(a + bow * u)
			var side := way.orthogonal() * 21.0 * (1.0 - u * 0.85)
			var k := pts.size()
			for s: float in [-1.0, 1.0]:
				pts.append((way * (8.0 + long * u) + side * s) * Vector2(1.0, 0.8))
				uvs.append(Vector2.ZERO)
				cols.append(Color(n / 255.0, 0.5 + 0.5 * s, u, 0.5))
			if i > 0:
				idx.append_array([k - 2, k - 1, k + 1, k - 2, k + 1, k])
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), idx, pts, cols, uvs)


## 예열: 바닥 길과 MultiMesh 길을 다 데운다.
static func warm(parent: Node, sh: Shader) -> bool:
	if sh != SHADER:
		return false
	var some: Array[Vector4] = [Vector4(0, 0, -1, -1), Vector4(60, 10, -1, -1)]
	var pal := FlowPaletteData.new()
	var n := Node2D.new()
	n.material = pal.material(SHADER)
	n.draw.connect(func() -> void: ground(n, some, 46.0, 60.0))
	parent.add_child(n)
	var b := blades(some, pal.material(SHADER), 100.0)
	for m: ShaderMaterial in [n.material, b.material]:
		m.set_shader_parameter("tuft", PackedVector4Array(some + _rest(62)))
		m.set_shader_parameter("t", 1.0)
	n.add_child(b)
	return true


static func _rest(n: int) -> Array[Vector4]:
	var out: Array[Vector4] = []
	out.resize(n)
	return out
