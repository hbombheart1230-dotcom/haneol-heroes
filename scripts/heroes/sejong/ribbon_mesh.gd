class_name RibbonMesh
extends RefCounted
## 길 따라 점 여럿과 점마다 폭으로 만드는 띠 그물 (삼각형 목록, 한 장 = 그리기 한 번). 정음진 붓 획용.
## UV.x = 길 (0 꼬리 → 1 머리), UV.y = 폭 (-1 ~ 1), COLOR = 셰이더 값 (jeongeum_burst.gdshader).

var v := PackedVector2Array()
var uv := PackedVector2Array()
var c := PackedColorArray()


func strip(pts: PackedVector2Array, ws: PackedFloat32Array, ss: PackedFloat32Array, col: Color) -> void:
	var n := pts.size()
	var l := PackedVector2Array()
	var r := PackedVector2Array()
	for k in n:
		var tg := pts[mini(k + 1, n - 1)] - pts[maxi(k - 1, 0)]
		var nor := tg.orthogonal().normalized() if tg.length_squared() > 0.0001 else Vector2.UP
		l.append(pts[k] - nor * ws[k])
		r.append(pts[k] + nor * ws[k])
	for k in n - 1:
		if ws[k] + ws[k + 1] < 0.08:
			continue
		_tri(l[k], r[k], l[k + 1], Vector2(ss[k], -1.0), Vector2(ss[k], 1.0), Vector2(ss[k + 1], -1.0), col)
		_tri(r[k], r[k + 1], l[k + 1], Vector2(ss[k], 1.0), Vector2(ss[k + 1], 1.0), Vector2(ss[k + 1], -1.0), col)


func _tri(a: Vector2, b: Vector2, d: Vector2, ua: Vector2, ub: Vector2, ud: Vector2, col: Color) -> void:
	v.append_array(PackedVector2Array([a, b, d]))
	uv.append_array(PackedVector2Array([ua, ub, ud]))
	c.append_array(PackedColorArray([col, col, col]))


func commit(m: ArrayMesh) -> void:
	m.clear_surfaces()
	if v.is_empty():
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = c
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
