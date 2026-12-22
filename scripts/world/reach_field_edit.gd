class_name ReachFieldEdit
extends RefCounted
## 주머니 지도(ReachField)에서 막는 원이 빠졌을 때 (경복궁 엄폐 기둥이 깨짐) 지도 전체를 다시 만들지 않고 그 둘레만 고친다.
## 원이 빠지면 빈 칸만 늘어난다: 새로 빈 칸에서 이어진 칸들이 영웅이 다니는 덩어리에 닿으면 덩어리에 넣고, 넣은 칸만 넓힌다.
## 답은 처음부터 다시 만든 것과 같다 (다른 덩어리가 더 커지는 드문 경우는 null → 부르는 쪽이 다시 만든다). 끊김 12-04:
## 기둥이 깨질 때마다 다음 물리 틱이 지도 전체(PC 60ms, S20 ~150ms)를 기다렸다.


## f에서 원 c가 빠진 지도 (f는 그대로). 고쳐 쓸 수 없으면 null.
static func without(f: ReachField, c: Vector3) -> ReachField:
	if f._free.is_empty() or f._w <= 0:
		return null
	var g := ReachField.new()
	g._origin = f._origin
	g._px = f._px
	g._w = f._w
	g._h = f._h
	g._free = f._free.duplicate()
	g._main = f._main.duplicate()
	g._reach = f._reach.duplicate()
	g._poly = f._poly
	g._hero_r = f._hero_r
	g._circles = PackedVector3Array()
	var removed := false
	for x in f._circles:
		if not removed and x.is_equal_approx(c):
			removed = true
			continue
		g._circles.append(x)
	if not removed:
		return null
	var opened := _open_cells(g, c)
	if opened.is_empty():
		return g
	var added: Variant = _join_main(g, opened)
	if added == null:
		return null
	_grow_into(g, added)
	return g


## 원 c 둘레에서 이제 비는 칸 (걸을 곳 안, 다른 원 밖). g._free에 1로 적는다.
static func _open_cells(g: ReachField, c: Vector3) -> PackedInt32Array:
	var out := PackedInt32Array()
	var r := c.z + g._hero_r
	var lo := g._cell(Vector2(c.x - r, c.y - r))
	var hi := g._cell(Vector2(c.x + r, c.y + r))
	for j in range(maxi(lo.y, 0), mini(hi.y, g._h - 1) + 1):
		for i in range(maxi(lo.x, 0), mini(hi.x, g._w - 1) + 1):
			var k := j * g._w + i
			var at := g._center(i, j)
			if g._free[k] == 1 or at.distance_to(Vector2(c.x, c.y)) >= r or not WalkArea.contains(g._poly, at):
				continue
			var blocked := false
			for o in g._circles:
				if at.distance_to(Vector2(o.x, o.y)) < o.z + g._hero_r:
					blocked = true
					break
			if not blocked:
				g._free[k] = 1
				out.append(k)
	return out


## 새로 빈 칸에서 4방향으로 이어진 빈 칸(덩어리 밖) 묶음들: 덩어리에 닿으면 덩어리에 넣는다. 넣은 칸들 (넣은 것 없으면 빈 배열).
## 덩어리에 안 닿는 묶음이 덩어리보다 커지면 가장 큰 덩어리가 바뀌므로 null.
static func _join_main(g: ReachField, seeds: PackedInt32Array) -> Variant:
	var n := g._w * g._h
	var main_n := 0
	for v in g._main:
		main_n += v
	var seen := {}
	var added := PackedInt32Array()
	for s in seeds:
		if seen.has(s) or g._main[s] == 1:
			continue
		var comp := PackedInt32Array([s])
		seen[s] = true
		var touches := false
		var q := 0
		while q < comp.size():
			var k := comp[q]
			q += 1
			var x := k % g._w
			for nb in [k - 1 if x > 0 else -1, k + 1 if x < g._w - 1 else -1, k - g._w, k + g._w]:
				if nb < 0 or nb >= n:
					continue
				if g._main[nb] == 1:
					touches = true
				elif g._free[nb] == 1 and not seen.has(nb):
					seen[nb] = true
					comp.append(nb)
		if touches:
			for k in comp:
				g._main[k] = 1
			added.append_array(comp)
			main_n += comp.size()
		elif comp.size() >= main_n:  # 같은 크기도: 예전 셈은 먼저 찾은 덩어리를 고르므로 다시 만든다
			return null
	return added


## 넣은 칸들을 몸 반지름만큼 넓혀 닿는 곳에 더한다 (덩어리 ∪ 넣은 칸을 넓힌 것 = 각각 넓힌 것의 합).
static func _grow_into(g: ReachField, cells: PackedInt32Array) -> void:
	var w := g._w
	var h := g._h
	var front := cells
	var seen := {}  # 넣은 칸에서의 거리로 따로 센다 (원래 닿는 곳 칸에서 멈추면 그 너머를 놓친다)
	for k in cells:
		g._reach[k] = 1
		seen[k] = true
	for _step in ReachField.grow_steps(g._hero_r, g._px):
		var next := PackedInt32Array()
		for k in front:
			var x := k % w
			var y := k / w
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nx := x + dx
					var ny := y + dy
					if nx < 0 or ny < 0 or nx >= w or ny >= h:
						continue
					var nb := ny * w + nx
					if not seen.has(nb):
						seen[nb] = true
						g._reach[nb] = 1
						next.append(nb)
		front = next
