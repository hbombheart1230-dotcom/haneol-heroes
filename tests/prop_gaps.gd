class_name PropGaps
extends RefCounted
## 전장에 놓인 물건 사이 틈 (32): 눈으로는 지나갈 듯한데 몸이 걸리는 틈을 찾는다. 시험(test_prop_gaps)과 목록 도구(tools/audit/prop_gaps_list.gd)가 같이 쓴다.
## 게임이 쌓는 막는 원 그대로: Arena·ZoneLook이 만든 것(지도 그림 + 흩뿌린 소품 + 구역 표지)에 엄폐 돌(CoverData)을 더한다.

const LOW := 20.0
const HIGH := 75.0
const EXIT_NEAR := 300.0


## 전장 하나의 구역마다 {title, poly, exits, circles: Array[{c, from}]}.
static func zones_of(st: StageTheme, arena: Arena) -> Array[Dictionary]:
	arena.apply_theme(st)
	var out: Array[Dictionary] = []
	if st.zones.is_empty():
		out.append(_row(st, null, arena))
	for z in st.zones:
		ZoneLook.apply(arena, z, st)
		out.append(_row(st, z, arena))
	return out


static func _row(st: StageTheme, z: ZoneData, arena: Arena) -> Dictionary:
	var names := {}
	for it: Array in arena.props.items:
		for c in Obstacles.from_props([it], st):
			names[c] = "소품 " + st.prop_textures[it[3]].resource_path.get_file().get_basename()
	if z:
		for c in ZoneLandmarkData.all_blockers(z.landmarks):
			names[c] = "표지"
	var circles: Array[Dictionary] = []
	for c in arena.obstacles.circles:
		circles.append({"c": c, "from": names.get(c, "그림")})
	for h: StageHazardData in (z.hazards_in(st) if z else st.hazards):
		if h is CoverData:
			var s := CoverState.new(h as CoverData)
			for i in s.at.size():
				if not circles.any(func(d: Dictionary) -> bool: return (d["c"] as Vector3).is_equal_approx(s.circle(i))):
					circles.append({"c": s.circle(i), "from": "엄폐 돌"})
	return {"title": z.title if z else st.title, "circles": circles, "exits": z.exits if z else PackedVector2Array(),
		"poly": z.walk_area if z and z.walk_area.size() >= 3 else st.walk_area}


## 구역 하나에서 틈이 low~high px인 물건 짝 {a, b, gap, at, exit, sealed}. 틈 가운데가 걸을 곳 밖이거나 다른 물건 속이면 뺀다 (지나갈 듯 보이지 않음).
static func gaps(row: Dictionary, low := LOW, high := HIGH) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var list: Array[Dictionary] = row["circles"]
	var poly: PackedVector2Array = row["poly"]
	for i in list.size():
		for j in range(i + 1, list.size()):
			var a: Vector3 = list[i]["c"]
			var b: Vector3 = list[j]["c"]
			var pa := Vector2(a.x, a.y)
			var pb := Vector2(b.x, b.y)
			var g := pa.distance_to(pb) - a.z - b.z
			if g < low or g > high:
				continue
			var at := pa + pa.direction_to(pb) * (a.z + g * 0.5)
			if poly.size() >= 3 and not WalkArea.contains(poly, at):
				continue
			var inside := false
			for k in list.size():
				var c: Vector3 = list[k]["c"]
				inside = inside or (k != i and k != j and at.distance_to(Vector2(c.x, c.y)) < c.z)
			if inside:
				continue
			var near := INF
			for e: Vector2 in row["exits"]:
				near = minf(near, at.distance_to(e))
			out.append({"a": list[i], "b": list[j], "gap": g, "at": at, "exit": near})
	return out


static func line(id: String, title: String, g: Dictionary) -> String:
	return "%s | %s | 자리 (%.0f, %.0f) | 틈 %.0f | %s %s ~ %s %s | 넘는 자리까지 %s" % [id, title, g["at"].x, g["at"].y, g["gap"],
		g["a"]["from"], g["a"]["c"], g["b"]["from"], g["b"]["c"], "%.0f" % g["exit"] if g["exit"] < INF else "-"]
