class_name InkTornEdge
extends RefCounted
## 그림 끝에서 곧게 잘린 몸을 붓으로 쓸다 만 것처럼 끝낸다 (12-28 출시 눈 확인: 등장 그림의 곧은 잘림).
## 몸이 그림 끝에 닿은 자리(BossIntroData.cut)만 잔 가닥으로 나눠, 가닥마다 다른 데서 먹으로 짙어지다 끊긴다. 나머지는 그대로.
## 그림을 고치지도 셰이더를 쓰지도 않는다: 꼭짓점 색(먹색·투명도)만 다른 같은 그림의 그물. 난수 없음 (씨앗에서 셈).

## BossIntroData.cut의 변.
const LEFT := 1
const TOP := 2
const RIGHT := 4
const BOTTOM := 8
## 변 하나를 나누는 가닥 수.
const STRANDS := 128
## 위·아래는 좌우보다 얕게 (얼굴이 위에 가깝다).
const TOP_K := 0.6
## 닿은 자리 밖으로 이만큼(가닥)에 걸쳐 온전한 몸으로 돌아온다.
const PAD := 5
## 닿은 길이가 이 몫보다 짧으면 그만큼 얕게 (가장 얕아도 SHALLOW배).
const FULL_LEN := 0.2
const SHALLOW := 0.4

static var _cache := {}


## 0~1 네모 그물 (UV = 자리). name = 그림마다 다른 이름 (씨앗과 담아 두기 열쇠), cut = 닿은 자리들 (변, 처음, 끝), depth = 끊기는 깊이 (그림 폭 비율).
static func mesh_of(name: String, cut: PackedVector3Array, depth: float) -> ArrayMesh:
	var key := "%s|%.3f|%d" % [name, depth, hash(cut)]
	if not _cache.has(key):
		_cache[key] = _build(cut, depth, name.hash() % 1000)
	return _cache[key]


## 변의 띠 칸 수.
static func band(side: int, depth: float) -> int:
	return clampi(roundi(STRANDS * depth * (TOP_K if side & (TOP | BOTTOM) else 1.0)), 2, STRANDS / 2)


## 닿은 자리 하나의 가닥 범위 (처음, 끝), 돌아오는 자리까지.
static func reach(span: Vector3) -> Vector2i:
	return Vector2i(maxi(floori(span.y * STRANDS) - PAD, 0), mini(ceili(span.z * STRANDS) + PAD, STRANDS))


## 가닥마다 끊기는 자리 (띠 깊이의 몫, 0 = 안 끊김): 큰 굴곡 + 작은 굴곡 + 털.
static func ends(span: Vector3, seed_: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(STRANDS + 1)
	var r := reach(span)
	var a := floori(span.y * STRANDS)
	var b := ceili(span.z * STRANDS)
	var sd := seed_ * 31 + int(span.x) * 977
	var k := clampf((span.z - span.y) / FULL_LEN, SHALLOW, 1.0)
	for s in range(r.x, r.y + 1):
		var near := clampf(1.0 - maxf(a - s, s - b) / PAD, 0.0, 1.0)
		out[s] = near * k * (0.06 + 0.52 * _wave(sd, s, 23) + 0.22 * _wave(sd + 3, s, 7) + 0.16 * _hash(sd + 5, s))
	return out


## 끝에서 t(띠 깊이의 몫)만큼 들어온 자리의 (먹 밝기, 투명도). end = 이 가닥이 끊기는 자리.
static func tone(end: float, t: float) -> Vector2:
	if end <= 0.0 or t >= 1.0:
		return Vector2.ONE
	return Vector2(lerpf(0.1, 1.0, smoothstep(end * 0.75, minf(end * 1.35 + 0.04, 1.0), t)), smoothstep(end * 0.62, end, t))


static func _wave(sd: int, s: int, span: int) -> float:
	return lerpf(_hash(sd, s / span), _hash(sd, s / span + 1), smoothstep(0.0, 1.0, float(s % span) / span))


static func _hash(a: int, b: int) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


## 줄을 닿은 자리와 띠 안쪽 끝에서 나눠, 끊기는 칸만 잘게 · 나머지는 큰 네모 한 장씩.
static func _build(cut: PackedVector3Array, depth: float, seed_: int) -> ArrayMesh:
	var xs := {0: true, STRANDS: true}
	var ys := {0: true, STRANDS: true}
	var parts: Array[Dictionary] = []
	for span in cut:
		var side := int(span.x)
		var n := band(side, depth)
		var r := reach(span)
		var rect := Rect2i(0, r.x, n, r.y - r.x)
		if side == RIGHT:
			rect = Rect2i(STRANDS - n, r.x, n, r.y - r.x)
		elif side == TOP:
			rect = Rect2i(r.x, 0, r.y - r.x, n)
		elif side == BOTTOM:
			rect = Rect2i(r.x, STRANDS - n, r.y - r.x, n)
		for v in [rect.position.x, rect.end.x]:
			xs[v] = true
		for v in [rect.position.y, rect.end.y]:
			ys[v] = true
		parts.append({"side": side, "n": n, "rect": rect, "ends": ends(span, seed_)})
	var xl := xs.keys()
	var yl := ys.keys()
	xl.sort()
	yl.sort()
	var a := [PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
	for j in yl.size() - 1:
		for i in xl.size() - 1:
			var block := Rect2i(xl[i], yl[j], xl[i + 1] - xl[i], yl[j + 1] - yl[j])
			_block(a, block, parts.filter(func(p: Dictionary) -> bool: return (p["rect"] as Rect2i).encloses(block)))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = a[0]
	arr[Mesh.ARRAY_TEX_UV] = a[0]
	arr[Mesh.ARRAY_COLOR] = a[1]
	arr[Mesh.ARRAY_INDEX] = a[2]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func _block(a: Array, r: Rect2i, parts: Array) -> void:
	var step := r.size if parts.is_empty() else Vector2i.ONE
	var cols := r.size.x / step.x
	var rows := r.size.y / step.y
	var pts := PackedVector2Array()
	var tint := PackedColorArray()
	var idx := PackedInt32Array()
	var base: int = a[0].size()
	for y in rows + 1:
		for x in cols + 1:
			var at := r.position + Vector2i(x, y) * step
			var c := Vector2.ONE
			for p: Dictionary in parts:
				var side: int = p["side"]
				var along := at.y if side & (LEFT | RIGHT) else at.x
				var into := at.x if side == LEFT else (STRANDS - at.x if side == RIGHT else (at.y if side == TOP else STRANDS - at.y))
				c *= tone(p["ends"][along], float(into) / int(p["n"]))
			pts.append(Vector2(at) / STRANDS)
			tint.append(Color(c.x, c.x, c.x, c.y))
			if x < cols and y < rows:
				var i := base + y * (cols + 1) + x
				idx.append_array(PackedInt32Array([i, i + 1, i + cols + 2, i, i + cols + 2, i + cols + 1]))
	a[0].append_array(pts)
	a[1].append_array(tint)
	a[2].append_array(idx)
