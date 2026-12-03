extends GdUnitTestSuite
## 벽 옆 주머니·쐐기 막기 (2026-12-04, 난이도 탐침 ㉮·㉯ — 초충도 수박밭에서 영웅이 벽과 원 사이에 갇히고 들쥐가 머묾).
## 모든 무대·구역의 막는 원을 걷는 영역 테두리와 서로에 대해 본다 (tools/audit/pocket_scan.py와 같은 규칙):
## - 주머니: 원-벽·원-원 틈이 0보다 크고 영웅 지름(44)보다 좁음 → 끼어 머문다. 하나도 두지 않는다.
## - 쐐기: 벽을 넘는 원의 가운데가 영웅이 벽 따라 걷는 줄보다 충분히 밖이 아님 → 벽 따라 오면 벽 쪽으로 밀리거나
##   15도 안 정면 충돌이라 미끄러지지 않고 선다 (영웅 몸 wall_min_slide_angle). 큰 소품이 모서리에 박힌 아래 몇 곳만
##   그림 때문에 남김 (가운데를 벽 밖으로 빼면 원이 소품보다 훨씬 커지거나 들어서는 자리를 덮음) — 끼임 풀기(corner-unstick)가 안전망.

const HERO_R := 22.0
## 남긴 쐐기 (무대 id, 원 가운데).
const ALLOWED_WEDGES := [
	["chochungdo", Vector2(-742, 888)],  # 수박: 그림이 벽에서 380px, 가운데를 빼면 들어서는 자리(-769,700)를 덮음
	["hansan_1592", Vector2(-21, -1268)],  # 뱃머리 가운데 짐
	["hansan_1592", Vector2(-865, 915)],  # 왼쪽 상자 더미
	["hansan_1592", Vector2(-682, 1151)],  # 왼쪽 아래 항아리
	["manchuria_395", Vector2(-695, -1275)],  # 모서리 큰 바위들
	["manchuria_395", Vector2(799, -1213)],
	["manchuria_395", Vector2(799, 1110)],
	["manchuria_395", Vector2(342, 1276)],
]


func test_no_pockets_or_new_wedges_in_any_stage() -> void:
	var bad: Array[String] = []
	for f in DirAccess.get_files_at("res://data/stages"):
		if not f.ends_with(".tres"):
			continue
		var st := load("res://data/stages/" + f) as StageTheme
		if st == null:
			continue
		if not st.map_blockers.is_empty() and st.walk_area.size() >= 3:
			bad.append_array(problems(String(st.id), "무대", st.walk_area, st.map_blockers))
		for z in st.zones:
			if z.background_path != "" and not z.blockers.is_empty():
				var wa := z.walk_area if z.walk_area.size() >= 3 else st.walk_area
				if wa.size() >= 3:
					bad.append_array(problems(String(st.id), "구역 " + z.title, wa, z.blockers))
	assert_array(bad).override_failure_message("\n".join(bad)).is_empty()


## 구역 들어서는 자리가 막는 원 안이면 영웅이 원 속에서 시작한다 (난간 자리는 exit_reach 480 안이면 되니 보지 않음).
func test_zone_entries_clear_of_blockers() -> void:
	var bad: Array[String] = []
	for f in DirAccess.get_files_at("res://data/stages"):
		var st := load("res://data/stages/" + f) as StageTheme if f.ends_with(".tres") else null
		if st == null:
			continue
		for z in st.zones:
			var list := st.map_blockers if z.background_path == "" else z.blockers
			var pts: Array[Vector2] = [z.entry]
			for pt in pts:
				for c in list:
					if pt != Vector2.ZERO and pt.distance_to(Vector2(c.x, c.y)) < c.z + HERO_R:
						bad.append("%s %s %s 가 원 %s 안" % [st.id, z.title, pt, c])
	assert_array(bad).override_failure_message("
".join(bad)).is_empty()


func test_rules_catch_pocket_and_wedge() -> void:
	var sq := PackedVector2Array([Vector2(-500, -500), Vector2(500, -500), Vector2(500, 500), Vector2(-500, 500)])
	assert_int(problems("t", "", sq, PackedVector3Array([Vector3(450, 0, 30)])).size()).is_equal(1)  # 벽 틈 20
	assert_int(problems("t", "", sq, PackedVector3Array([Vector3(450, 0, 80)])).size()).is_equal(1)  # 쐐기
	assert_int(problems("t", "", sq, PackedVector3Array([Vector3(545, 0, 150)])).size()).is_equal(0)  # 가운데 벽 밖
	assert_int(problems("t", "", sq, PackedVector3Array([Vector3(0, 0, 50), Vector3(120, 0, 50)])).size()).is_equal(1)  # 원 사이 20
	assert_int(problems("t", "", sq, PackedVector3Array([Vector3(0, 0, 50), Vector3(160, 0, 50)])).size()).is_equal(0)


static func problems(id: String, where: String, poly: PackedVector2Array, circles: PackedVector3Array) -> Array[String]:
	var out: Array[String] = []
	var slide := sin(deg_to_rad(15.0))
	for c in circles:
		var p := Vector2(c.x, c.y)
		if not Geometry2D.is_point_in_polygon(p, poly):
			continue
		var d := INF
		for i in poly.size():
			d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i - 1], poly[i])))
		var gap := d - c.z
		if gap > 0.0 and gap < HERO_R * 2.0:
			out.append("%s %s 벽 주머니 %s 틈 %.0f" % [id, where, c, gap])
		elif gap <= 0.0 and d > HERO_R - (c.z + HERO_R) * slide and not _allowed(id, p):
			out.append("%s %s 벽 쐐기 %s (가운데를 벽 밖으로 빼거나 벽에서 44 넘게 떼기)" % [id, where, c])
	for i in circles.size():
		for j in range(i + 1, circles.size()):
			var a := circles[i]
			var b := circles[j]
			var g := Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)) - a.z - b.z
			if g >= 0.0 and g < HERO_R * 2.0:
				out.append("%s %s 원 사이 주머니 %s %s 틈 %.0f" % [id, where, a, b, g])
	return out


static func _allowed(id: String, p: Vector2) -> bool:
	for w in ALLOWED_WEDGES:
		if w[0] == id and (w[1] as Vector2).distance_to(p) < 1.0:
			return true
	return false
