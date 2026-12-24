class_name SjLetterMesh
extends RefCounted
## 훈민정음 글자의 붓 획 그물 (SjBand, 28): 획 길은 JamoStrokes(바른 획순) 그대로, 글자마다 띠로 만들어 묶음 하나에 담는다.
## 셰이더가 제 글자만 남기고, 길 몫으로 그어 나간다 — 그물은 한 번만 만든다.
## 점: 자리 = 획 가운데 길(칸 −0.5~0.5), UV.x = 옆(−1~1) + 4 × 글자 번호, UV.y = 글자 전체에서의 길 몫, COLOR.rg = 옆 방향, b = 굵기 몫 ÷ 2, a = 그 획 안의 몫.

const STEP := 0.08  # 점 사이 (칸 몫)
const ROUND := 2  # 모서리를 둥글리는 횟수: 붓을 눌러 돌린 자국
const TURN := 0.5  # 모서리에서 붓이 눌리는 만큼
const TILT := 0.055  # 라디안
const BOW := 0.018  # 칸 몫
const LIFT := 0.12  # 획과 획 사이 붓을 드는 만큼 (길이 몫처럼 셈)
const FAR := AABB(Vector3(-900, -900, -1), Vector3(1800, 1800, 2))

static var _made := {}  # 글자 묶음 → 그물 (판을 넘어 쥔다)


## chars에 나오는 글자들 (겹침 없이, 나온 차례). 줄마다 제 글자만 담은 그물을 쓴다: 글자 하나를 그릴 때 그물의 모든 점을 셈하므로 작을수록 싸다.
static func letters_of(chars: String) -> String:
	var out := ""
	for ch in chars:
		if JamoStrokes.has(ch) and not out.contains(ch):
			out += ch
	return out


## 묶음에서의 글자 번호 (없으면 0).
static func index(ch: String, letters: String) -> int:
	return maxi(letters.find(ch), 0)


## 그 글자 묶음의 그물 (letters_of의 결과로 부른다). 처음 한 번만 만든다.
static func mesh(letters: String) -> ArrayMesh:
	if not _made.has(letters):
		var m := _build(letters)
		m.custom_aabb = FAR
		_made[letters] = m
	return _made[letters]


## 획 하나의 고른 점들: 꺾인 데를 붓처럼 살짝 둥글린다 (끝점은 그대로).
static func path(s: Array) -> PackedVector2Array:
	var raw := JamoStrokes._points(s)
	var total := 0.0
	for i in range(1, raw.size()):
		total += raw[i].distance_to(raw[i - 1])
	var n := maxi(ceili(total / STEP), 3)
	var out := PackedVector2Array()
	for i in n + 1:
		out.append(JamoStrokes._at(raw, total * i / n))
	if not (s[0] is String):  # 손으로 쓴 글씨: 오른쪽이 살짝 들리고 곧은 획도 조금 휜다
		for i in out.size():
			var t := float(i) / n
			var way := (raw[-1] - raw[0]).orthogonal().normalized()
			out[i] = out[i].rotated(-TILT) + way * sin(t * PI) * BOW
	for _r in ROUND:
		var soft := out.duplicate()
		for i in range(1, out.size() - 1):
			soft[i] = out[i] * 0.5 + (out[i - 1] + out[i + 1]) * 0.25
		out = soft
	return out


## 붓의 눌림: 첫머리는 눌러 굵고, 가운데는 고르고, 끝은 들려 가늘다.
static func press(t: float) -> float:
	if t < 0.16:
		return lerpf(0.75, 1.45, sin(t / 0.16 * PI * 0.5))
	if t < 0.42:
		return lerpf(1.45, 0.82, sin((t - 0.16) / 0.26 * PI * 0.5))
	if t < 0.82:
		return lerpf(0.82, 1.15, (t - 0.42) / 0.4)  # 끝에서 한 번 더 눌렀다
	return lerpf(1.15, 0.8, pow((t - 0.82) / 0.18, 1.6))  # 든다 (뾰족하게 모으지 않는다: 털이 몰려 몽당연필처럼 보였다)


## 그 점에서 꺾인 정도 0~1 (직각이면 1쯤, 앞뒤 점으로).
static func turn(w: PackedVector2Array, i: int) -> float:
	var a := w[i] - w[maxi(i - 1, 0)]
	var b := w[mini(i + 1, w.size() - 1)] - w[i]
	return clampf(absf(a.angle_to(b)) / (PI * 0.5) * 1.3, 0.0, 1.0) if a.length() > 0.001 and b.length() > 0.001 else 0.0


static func _build(letters: String) -> ArrayMesh:
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var tri := PackedInt32Array()
	for li in letters.length():
		var ways: Array[PackedVector2Array] = []
		var lens := PackedFloat32Array()
		var total := 0.0
		for s: Array in JamoStrokes.STROKES[letters[li]]:
			var w := path(s)
			var l := 0.0
			for i in range(1, w.size()):
				l += w[i].distance_to(w[i - 1])
			ways.append(w)
			lens.append(l)
			total += l + LIFT
		total -= LIFT
		var gone := 0.0
		for k in ways.size():
			var w := ways[k]
			var base := v.size()
			for i in w.size():
				var t := float(i) / (w.size() - 1)
				var ahead := w[mini(i + 1, w.size() - 1)] - w[maxi(i - 1, 0)]
				var side := ahead.orthogonal().normalized()
				for u: float in [-1.0, 1.0]:
					v.append(w[i])
					uv.append(Vector2(u + 4.0 * li, (gone + lens[k] * t) / total))
					col.append(Color(side.x * 0.5 + 0.5, side.y * 0.5 + 0.5, minf(press(t) * (1.0 + TURN * turn(w, i)), 2.0) * 0.5, t))
				if i > 0:
					var a := base + i * 2
					tri.append_array([a - 2, a - 1, a, a - 1, a + 1, a])
			gone += lens[k] + LIFT
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = tri
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
