class_name VolleyFan
extends RefCounted
## 북에 맞춘 일제 사격의 예고를 한 덩어리로 (메인 12-22): 줄 열 명의 조준선이 한 점에 모여 붉게 뭉치던 것 → 탄들이 실제로 지나가는
## 폭 전체를 채움 하나 + 두 가장자리 붓 획으로. 가장자리 밖 = 맞지 않는 자리. 판정·탄·예고 길이는 그대로 (그림만).
## 깊이(가운데 방향으로 나아간 거리)마다 모든 탄 띠의 가장 왼쪽·오른쪽을 잰다: 영웅 쪽으로 모였다가 지나서 벌어지는 모양 그대로.

const ROWS := 22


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
	return e.formation != null and e.formation.together and TroopLink.on() and TroopLink.data().fan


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
	var fill := Color(seal, lerpf(o.fan_fill.x, o.fan_fill.y, k) + (0.12 if flash else 0.0))
	var edge := Color(seal.lightened(0.45), 1.0) if flash else Color(seal, lerpf(0.7, 1.0, k))
	var dir: Vector2 = f["dir"]
	var side := dir.orthogonal()
	var base: Vector2 = f["base"]
	var rows: Array = f["rows"]
	var g := TelegraphPaint.GRAIN_UV
	var n := rows.size() - 1
	for i in n:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		var a0 := base + dir * float(a[0])
		var b0 := base + dir * float(b[0])
		var q := PackedVector2Array([a0 + side * float(a[1]), b0 + side * float(b[1]), b0 + side * float(b[2]), a0 + side * float(a[2])])
		if float(b[0]) > float(f["front"]):  # 사수들 사이는 채우지 않는다 (무릎 꿇은 줄이 보이게), 가장자리만
			var v0 := g.position.y + g.size.y * float(i) / n
			var v1 := g.position.y + g.size.y * float(i + 1) / n
			wash.tex_quad(q, PackedColorArray([fill, fill, fill, fill]),
				PackedVector2Array([Vector2(g.position.x, v0), Vector2(g.position.x, v1), Vector2(g.end.x, v1), Vector2(g.end.x, v0)]))
		_edge(rim, q[0], q[1], side, o.fan_edge, edge, i, n)
		_edge(rim, q[3], q[2], side, o.fan_edge, edge, i, n)
	return true


## 가장자리 한 토막: 한지 밑획 위에 인주 붓 획 (붓 그림 가로로 이어짐).
static func _edge(b: InkBatch, a: Vector2, z: Vector2, side: Vector2, w: float, col: Color, i: int, n: int) -> void:
	var u0 := float(i) / n
	var u1 := float(i + 1) / n
	for pass_i in 2:
		var ww := w * (1.7 if pass_i == 0 else 1.0)
		var c := Color(Ink.PAPER, 0.75 * col.a) if pass_i == 0 else col
		var h0 := side * ww * 0.5 * (0.75 + 0.5 * TelegraphPaint._wave(i, 3.0, 0.5))
		var h1 := side * ww * 0.5 * (0.75 + 0.5 * TelegraphPaint._wave(i + 1, 3.0, 0.5))
		b.tex_quad(PackedVector2Array([a - h0, z - h1, z + h1, a + h0]), PackedColorArray([c, c, c, c]),
			PackedVector2Array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)]))
