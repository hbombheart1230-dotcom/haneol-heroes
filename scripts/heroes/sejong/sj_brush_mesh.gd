class_name SjBrushMesh
extends RefCounted
## 세종 변형의 큰 붓 획 그물 (32, sj_brush.gdshader): 글자의 획 하나하나 또는 길 여럿을 그물 하나로 (그리기 한 번).

const FAR := AABB(Vector3(-900, -900, -1), Vector3(1800, 1800, 2))


## 글자 ch의 획들을 copies겹으로. 칸 좌표 (−0.5~0.5).
static func letter(ch: String, copies: int) -> ArrayMesh:
	var ways: Array[PackedVector2Array] = []
	for c in copies:
		for s: Array in JamoStrokes.STROKES[ch]:
			ways.append(SjLetterMesh.path(s))
	return ribbons(ways, 1.0)


## 획마다 가운데 (칸).
static func mids(ch: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	for s: Array in JamoStrokes.STROKES[ch]:
		var w := SjLetterMesh.path(s)
		out.append((w[0] + w[-1]) * 0.5)
	return out


## 길 여럿 → 띠 그물. unit = 길이 단위 (칸이면 1, px면 100).
static func ribbons(ways: Array[PackedVector2Array], unit: float) -> ArrayMesh:
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var tri := PackedInt32Array()
	for k in ways.size():
		var w := ways[k]
		var total := 0.0
		for i in range(1, w.size()):
			total += w[i].distance_to(w[i - 1])
		var base := v.size()
		var gone := 0.0
		for i in w.size():
			if i > 0:
				gone += w[i].distance_to(w[i - 1])
			var t := gone / maxf(total, 0.001)
			var side := (w[mini(i + 1, w.size() - 1)] - w[maxi(i - 1, 0)]).orthogonal().normalized()
			for u: float in [-1.0, 1.0]:
				v.append(w[i])
				uv.append(Vector2(u + 4.0 * k, total / unit * (4.0 if unit == 1.0 else 1.0)))
				col.append(Color(side.x * 0.5 + 0.5, side.y * 0.5 + 0.5, minf(press(t), 2.0) * 0.5, t))
			if i > 0:
				var a := base + i * 2
				tri.append_array([a - 2, a - 1, a, a - 1, a + 1, a])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = tri
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = FAR
	return m


## 붓 눌림: 처음에 꾹 눌러 대고 가며 가늘어진다 (양 끝이 같이 굵으면 뼈다귀처럼 보인다).
static func press(t: float) -> float:
	return 1.4 - 0.55 * smoothstep(0.0, 0.3, t) - 0.25 * smoothstep(0.6, 1.0, t)


## 몸 아래 층에 놓는다 (SkillArtLayer.place와 같은 자리: 바닥 위, 적과 영웅 아래).
static func under(n: Node2D) -> void:
	var f := Feedback.instance
	if f == null or f.feel == null or f.fx == null or not SkillArtLayer.under(f):
		return
	if n.get_parent() == f.fx.get_parent():
		n.get_parent().move_child(n, f.fx.get_index() + 1)
	n.z_as_relative = false
	n.z_index = f.feel.skill_art_z
