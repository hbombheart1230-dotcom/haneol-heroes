class_name VolleyFan
extends RefCounted
## 북에 맞춘 일제 사격의 예고를 한 덩어리로 (메인 12-22): 줄 열 명의 조준선이 한 점에 모여 붉게 뭉치던 것 → 탄들이 실제로 지나가는
## 폭 전체를 채움 하나 + 두 가장자리 붓 획으로. 가장자리 밖 = 맞지 않는 자리. 판정·탄·예고 길이는 그대로 (그림만).
## 깊이(가운데 방향으로 나아간 거리)마다 모든 탄 띠의 가장 왼쪽·오른쪽을 잰다: 영웅 쪽으로 모였다가 지나서 벌어지는 모양 그대로.

const ROWS := 22
## 그리는 토막 길이(px)·가로 결 수·가장자리 떨림(px, 판정 폭에서 이만큼 안).
const CUT_PX := 22.0
const COLS := 8
const WOBBLE := 5.0


## 순수: 사수 자리·방향·사거리·맞는 반폭 → {base, dir, front, rows: [[깊이, 왼쪽, 오른쪽]…]}. front = 가장 앞 사수 깊이. 못 만들면 빈 값.
static func extents(from: PackedVector2Array, dirs: PackedVector2Array, reach: float, half: float) -> Dictionary:
	var dir := Vector2.ZERO
	var base := Vector2.ZERO
	for i in from.size():
		dir += dirs[i]
		base += from[i]
	if from.is_empty() or dir.length() < from.size() * 0.5:  # 저마다 다른 쪽 (둘러싼 대형): 한 덩어리로 못 그린다
		return {}
	dir = dir.normalized()
	base /= from.size()
	var side := dir.orthogonal()
	var near := INF
	var front := -INF
	var far := -INF
	for i in from.size():
		var p := (from[i] - base).dot(dir)
		near = minf(near, p)
		front = maxf(front, p)
		far = maxf(far, p + reach * dirs[i].dot(dir))
	var rows: Array = []
	for r in ROWS + 1:
		var t := lerpf(near, far, float(r) / ROWS)
		var lo := INF
		var hi := -INF
		for i in from.size():
			var c := dirs[i].dot(dir)
			var gone := t - (from[i] - base).dot(dir)
			if c <= 0.1 or gone < -0.01 or gone > reach * c + 0.01:
				continue
			var at := (from[i] - base).dot(side) + gone * dirs[i].dot(side) / c
			lo = minf(lo, at - half / c)
			hi = maxf(hi, at + half / c)
		if hi > lo:
			rows.append([t, lo, hi])
	return {"base": base, "dir": dir, "front": front, "rows": rows} if rows.size() > 1 else {}


## 한 덩어리로 묶을 사수인가: 북 첫 박에 함께 겨눈 줄 (FormationBrain.together).
static func joins(e: Enemy) -> bool:
	return e.formation != null and e.formation.together


## 줄 하나를 두 묶음에: 채움(번짐 그림)은 wash, 가장자리 붓 획은 rim. at = 층 좌표로 옮기는 변환.
static func paint(line: Array, layer: Node2D, wash: InkBatch, rim: InkBatch, k: float, flash: bool) -> bool:
	var from := PackedVector2Array()
	var dirs := PackedVector2Array()
	var reach := 0.0
	var d := RangedTelegraphData.default()
	var half := 0.0
	for e: Enemy in line:
		from.append(layer.to_local(e.global_position))
		dirs.append(e.attack.aim_dir)
		reach = maxf(reach, e.attack.data.projectile_range)
		half = maxf(half, e.attack.data.projectile_radius + d.band_hero_radius)
	var f := extents(from, dirs, reach, half)
	if f.is_empty():
		return false
	var o := TroopLink.data()
	var seal := TelegraphStyleData.default().seal()
	var fill := Color(seal, lerpf(o.fan_fill.x, o.fan_fill.y, k) + (o.fan_flash if flash else 0.0))
	var edge := Color(seal.lightened(0.45), 1.0) if flash else Color(seal, lerpf(o.fan_edge_start, 1.0, k))
	var dir: Vector2 = f["dir"]
	var side := dir.orthogonal()
	var base: Vector2 = f["base"]
	var rows: Array = f["rows"]
	var g := TelegraphPaint.GRAIN_UV
	var front := float(f["front"])
	var span := maxf(float((rows.back() as Array)[0]) - front, 1.0)
	# 촘촘한 토막: 두 가장자리를 붓 떨림만큼 출렁여 위쪽 끝·허리·바깥 변이 자로 그은 듯하지 않게 (판정 폭에서 WOBBLE px 안)
	var cuts := maxi(int(span / CUT_PX), 8)
	var last := PackedVector2Array()
	var la := PackedFloat32Array()
	for i in cuts + 1:
		var t := front + span * i / cuts
		var e := _at(rows, t)
		var pts := PackedVector2Array()
		var al := PackedFloat32Array()
		for c in COLS + 1:
			var u := float(c) / COLS
			var wob := ((TelegraphPaint._wave(i, 3.0, 0.45) - 0.5) * 2.0 * (1.0 - u) + (TelegraphPaint._wave(i, 11.0, 0.45) - 0.5) * 2.0 * u) * WOBBLE
			pts.append(base + dir * t + side * (lerpf(e.x, e.y, u) + wob))
			# 붓을 대고 떼는 자리: 결마다 들쭉날쭉 시작하고 마르며 끝난다
			var head := lerpf(o.fan_head.x, o.fan_head.y, TelegraphPaint._hash(c, 5.0))
			var tail := lerpf(o.fan_tail.x, o.fan_tail.y, TelegraphPaint._hash(c, 8.0))
			al.append(smoothstep(0.0, head, t - front) * smoothstep(0.0, tail, front + span - t))
		if i > 0:
			for c in COLS:
				var v0 := g.position.y + g.size.y * float(i - 1) / cuts
				var v1 := g.position.y + g.size.y * float(i) / cuts
				var u0 := g.position.x + g.size.x * float(c) / COLS
				var u1 := g.position.x + g.size.x * float(c + 1) / COLS
				wash.tex_quad(PackedVector2Array([last[c], pts[c], pts[c + 1], last[c + 1]]),
					PackedColorArray([Color(fill, fill.a * la[c]), Color(fill, fill.a * al[c]), Color(fill, fill.a * al[c + 1]), Color(fill, fill.a * la[c + 1])]),
					PackedVector2Array([Vector2(u0, v0), Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0)]))
			_edge(rim, last[0], pts[0], side, o.fan_edge, Color(edge, edge.a * al[0]), i, 3.0)
			_edge(rim, last[COLS], pts[COLS], side, o.fan_edge, Color(edge, edge.a * al[COLS]), i, 11.0)
		last = pts
		la = al
	return true


## 깊이 t에서 (왼쪽, 오른쪽): 잰 줄 사이는 곧게 잇는다.
static func _at(rows: Array, t: float) -> Vector2:
	for i in range(1, rows.size()):
		var b: Array = rows[i]
		if float(b[0]) >= t:
			var a: Array = rows[i - 1]
			var k := clampf((t - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001), 0.0, 1.0)
			return Vector2(lerpf(a[1], b[1], k), lerpf(a[2], b[2], k))
	var z: Array = rows.back()
	return Vector2(z[1], z[2])


## 가장자리 한 토막: 한지 밑획 위에 인주 마른 붓 획 (굵기가 출렁이고 군데군데 마름 — RangedTelegraph 조준선과 같은 결).
static func _edge(b: InkBatch, a: Vector2, z: Vector2, side: Vector2, w: float, col: Color, i: int, seed: float) -> void:
	var dry := 0.12 if TelegraphPaint._wave(i, seed + 31.0, 0.33) < 0.24 else 1.0
	var h0 := 0.3 + 1.4 * TelegraphPaint._wave(i, seed, 0.6)
	var h1 := 0.3 + 1.4 * TelegraphPaint._wave(i + 1, seed, 0.6)
	var u0 := float(i % 24) / 24.0
	var u1 := u0 + 1.0 / 24.0
	for under in [true, false]:
		var ww: float = w * (0.85 if under else 0.5)
		var c := Color(Ink.PAPER, 0.55 * col.a * dry) if under else Color(col, col.a * dry)
		b.tex_quad(PackedVector2Array([a - side * ww * h0, z - side * ww * h1, z + side * ww * h1, a + side * ww * h0]),
			PackedColorArray([c, c, c, c]), PackedVector2Array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)]))
