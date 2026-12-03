extends GdUnitTestSuite
## 벽 옆 주머니·쐐기 막기 (2026-12-04, 난이도 탐침 ㉮·㉯ — 초충도 수박밭에서 영웅이 벽과 원 사이에 갇히고 들쥐가 머묾).
## 모든 무대·구역의 막는 원을 걷는 영역 테두리와 서로에 대해 본다 (tools/audit/pocket_scan.py와 같은 규칙):
## - 주머니: 원-벽·원-원 틈이 0보다 크고 영웅 지름(44)보다 좁음 → 끼어 머문다. 하나도 두지 않는다.
## (지금 있는 것은 KNOWN 목록 — 새로 생기는 것만 막는다)
## - 쐐기: 벽을 넘는 원의 가운데가 영웅이 벽 따라 걷는 줄보다 충분히 밖이 아님 → 벽 따라 오면 벽 쪽으로 밀리거나
##   15도 안 정면 충돌이라 미끄러지지 않고 선다 (영웅 몸 wall_min_slide_angle, 여유 두고 22도). 큰 소품이 모서리에 박힌 아래 몇 곳만
##   그림 때문에 남김 (가운데를 벽 밖으로 빼면 원이 소품보다 훨씬 커지거나 들어서는 자리를 덮음) — 끼임 풀기(corner-unstick)가 안전망.

const HERO_R := 22.0
## 영웅 가운데는 테두리 위까지 온다 (WalkArea.clamp_point) — 벽 따라 오다 원에 부딪히는 각이 15도 안이면 미끄러지지 않고 선다.
## 딱 15도 언저리도 섰다 (수박밭 끝 바위 가운데 벽 밖 45, 시험 test_edge_props). 22도는 원이 커져 보통 후반 시뮬
## (초충도 씨앗 11 피하는 봇) 띠가 흔들려 16도 (2026-12-04, probe/pockets-deg16).
const SLIDE_DEG := 16.0
## 지금 있는 주머니·쐐기에 걸린 원 (전장 id → 원 가운데). 2026-12-04 메인 결정 B: 초충도만 고치고 한산·만주·경복궁은 그대로 둠
## (원 옮김이 보통 후반 시뮬 띠를 흔들어서) — 난이도 탐침에서 실제로 끼이는 곳만 그때 고친다. 여기 없는 원이 걸리면 실패 (새 주머니 막기).
## 초충도 수박(-742,888): 그림이 벽에서 380px, 가운데를 빼면 들어서는 자리(-769,700)를 덮음.
const KNOWN := {
	"chochungdo": [Vector2(-742, 888)],
	"gyeongbokgung_1433": [Vector2(-1125, -147), Vector2(-1022, -419), Vector2(-655, -1477), Vector2(745, 1348), Vector2(1079, 1091)],
	"hansan_1592": [Vector2(-865, 915), Vector2(-848, -749), Vector2(-682, 1151), Vector2(-678, -1113), Vector2(-618, -1030), Vector2(-491, -1168), Vector2(-486, 1301), Vector2(-21, -1268), Vector2(513, -1179), Vector2(623, 1268), Vector2(634, -992), Vector2(806, -749), Vector2(833, 1070), Vector2(888, -485), Vector2(543, -1132), Vector2(574, -1086), Vector2(604, -1039), Vector2(-586, -1064), Vector2(-554, -1099), Vector2(-523, -1134), Vector2(-819, 974), Vector2(-774, 1033), Vector2(-728, 1092)],  # 뒤 아홉: 맞닿은 원 셋 쌍 사이 이음 원 (2026-12-04, 홈 없애기)
	"manchuria_395": [Vector2(-923, -736), Vector2(-881, 820), Vector2(-695, -1275), Vector2(-363, -1400), Vector2(342, 1276), Vector2(457, -1134), Vector2(799, -1213), Vector2(799, 1110), Vector2(892, -570), Vector2(892, 436)],
}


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


## 탐침 ㉮: 수박밭 오른쪽 끝을 따라 난간(872,724)으로 곧장 걸으면 끝 바위에 끼지 않고 내려간다 (영웅과 같은 떠 있는 몸).
func test_walk_down_right_edge_reaches_exit() -> void:
	var st := load("res://data/stages/chochungdo.tres") as StageTheme
	var obs: Obstacles = auto_free(Obstacles.new())
	add_child(obs)
	obs.build(st.map_blockers)
	var body: CharacterBody2D = auto_free(CharacterBody2D.new())
	body.collision_mask = Obstacles.LAYER
	body.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING  # main.tscn 영웅과 같게 (wall_min_slide_angle 15도 기본)
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	(shape.shape as CircleShape2D).radius = HERO_R
	body.add_child(shape)
	add_child(body)
	body.global_position = Vector2(869, -260)
	await get_tree().physics_frame
	var goal := Vector2(872, 724)
	for i in 360:  # 6초, 초당 330px
		body.velocity = (goal - body.global_position).normalized() * 330.0
		body.move_and_slide()
		body.global_position = WalkArea.clamp_point(st.walk_area, body.global_position)
		await get_tree().physics_frame
		if body.global_position.distance_to(goal) < 60.0:
			break
	assert_float(body.global_position.distance_to(goal)).is_less(60.0)


func test_rules_catch_pocket_and_wedge() -> void:
	var sq := PackedVector2Array([Vector2(-500, -500), Vector2(500, -500), Vector2(500, 500), Vector2(-500, 500)])
	assert_int(problems("t", "", sq, PackedVector3Array([Vector3(450, 0, 30)])).size()).is_equal(1)  # 벽 틈 20
	assert_int(problems("t", "", sq, PackedVector3Array([Vector3(450, 0, 80)])).size()).is_equal(1)  # 쐐기
	assert_int(problems("t", "", sq, PackedVector3Array([Vector3(545, 0, 150)])).size()).is_equal(1)  # 가운데 벽 밖 45 — 덜 비스듬
	assert_int(problems("t", "", sq, PackedVector3Array([Vector3(575, 0, 150)])).size()).is_equal(0)  # 가운데 벽 밖 75
	assert_int(problems("t", "", sq, PackedVector3Array([Vector3(0, 0, 50), Vector3(120, 0, 50)])).size()).is_equal(1)  # 원 사이 20
	assert_int(problems("t", "", sq, PackedVector3Array([Vector3(0, 0, 50), Vector3(160, 0, 50)])).size()).is_equal(0)


static func problems(id: String, where: String, poly: PackedVector2Array, circles: PackedVector3Array) -> Array[String]:
	var out: Array[String] = []
	var slide := sin(deg_to_rad(SLIDE_DEG))
	for c in circles:
		var p := Vector2(c.x, c.y)
		var d := INF
		for i in poly.size():
			d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i - 1], poly[i])))
		if not Geometry2D.is_point_in_polygon(p, poly):
			d = -d  # 가운데가 테두리 밖
		var gap := d - c.z
		if gap > 0.0 and gap < HERO_R * 2.0 and not _allowed(id, p):
			out.append("%s %s 벽 주머니 %s 틈 %.0f" % [id, where, c, gap])
		elif gap <= 0.0 and -d < (c.z + HERO_R) * slide and not _allowed(id, p):
			out.append("%s %s 벽 쐐기 %s: 가운데를 벽 밖 %.0f 넘게 빼거나 벽에서 44 넘게 떼기" % [id, where, c, (c.z + HERO_R) * slide])
	for i in circles.size():
		for j in range(i + 1, circles.size()):
			var a := circles[i]
			var b := circles[j]
			var g := Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)) - a.z - b.z
			if g >= 0.0 and g < HERO_R * 2.0 and not (_allowed(id, Vector2(a.x, a.y)) and _allowed(id, Vector2(b.x, b.y))):
				out.append("%s %s 원 사이 주머니 %s %s 틈 %.0f" % [id, where, a, b, g])
	return out


static func _allowed(id: String, p: Vector2) -> bool:
	for k in KNOWN.get(id, []):
		if (k as Vector2).distance_to(p) < 1.0:
			return true
	return false
