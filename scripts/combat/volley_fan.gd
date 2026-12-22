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
		if float(b[0]) <= float(f["front"]):
			continue  # 사수들 사이는 비운다 (무릎 꿇은 줄이 보이게)
		var a0 := base + dir * float(a[0])
		var b0 := base + dir * float(b[0])
		var q := PackedVector2Array([a0 + side * float(a[1]), b0 + side * float(b[1]), b0 + side * float(b[2]), a0 + side * float(a[2])])
		var out := lerpf(1.0, 0.35, smoothstep(0.7, 1.0, float(i + 1) / n))  # 끝자락은 붓이 마르듯 옅게
		var c := Color(fill, fill.a * out)
		var v0 := g.position.y + g.size.y * float(i) / n
		var v1 := g.position.y + g.size.y * float(i + 1) / n
		wash.tex_quad(q, PackedColorArray([c, c, c, c]),
			PackedVector2Array([Vector2(g.position.x, v0), Vector2(g.position.x, v1), Vector2(g.end.x, v1), Vector2(g.end.x, v0)]))
		var ec := Color(edge, edge.a * out)
		_edge(rim, q[0], q[1], side, o.fan_edge, ec, i, 3.0)
		_edge(rim, q[3], q[2], side, o.fan_edge, ec, i, 11.0)
	return true


## 가장자리 한 토막: 한지 밑획 위에 인주 마른 붓 획 (토막마다 굵기가 출렁이고 군데군데 마름 — RangedTelegraph 조준선과 같은 결).
static func _edge(b: InkBatch, a: Vector2, z: Vector2, side: Vector2, w: float, col: Color, i: int, seed: float) -> void:
	var cuts := 3
	for j in cuts:
		var m := i * cuts + j
		var p0 := a.lerp(z, float(j) / cuts)
		var p1 := a.lerp(z, float(j + 1) / cuts)
		var dry := 0.25 if TelegraphPaint._wave(m, seed + 31.0, 0.33) < 0.18 else 1.0
		var h0 := 0.45 + 1.1 * TelegraphPaint._wave(m, seed, 0.5)
		var h1 := 0.45 + 1.1 * TelegraphPaint._wave(m + 1, seed, 0.5)
		var u0 := float(m % 24) / 24.0
		var u1 := u0 + 1.0 / 24.0
		for under in [true, false]:
			var ww: float = w * (0.85 if under else 0.5)
			var c := Color(Ink.PAPER, 0.6 * col.a * dry) if under else Color(col, col.a * dry)
			b.tex_quad(PackedVector2Array([p0 - side * ww * h0, p1 - side * ww * h1, p1 + side * ww * h1, p0 + side * ww * h0]),
				PackedColorArray([c, c, c, c]), PackedVector2Array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)]))
