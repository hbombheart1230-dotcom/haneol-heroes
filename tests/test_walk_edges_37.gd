extends GdUnitTestSuite
## 걷는 끝 당기기 (37): 영웅이 그림의 난간·뒷벽·화로·바위 앞면을 밟고 서던 네 구역. 배경 그림에 맞춘 선이라
## 밟으면 안 되는 자리(bad)와 걸을 수 있어야 하는 자리(good)를 그림에서 잰 좌표로 못박는다 (몸 중심 기준, 발은 15px 아래).

const HERO_R := 22.0
const CASES := {
	"noryang_1598/좌초 대장선": {
		"bad": [Vector2(-700, 778), Vector2(-600, 740), Vector2(-440, 800), Vector2(-440, 700), Vector2(-300, 840), Vector2(-255, 885), Vector2(10, 1390)],
		"good": [Vector2(-700, 600), Vector2(-440, 640), Vector2(-300, 720), Vector2(-100, 780), Vector2(-100, 860), Vector2(-100, 930), Vector2(-120, 1040), Vector2(-150, 1390), Vector2(120, 760)]},
	"hansan_1592/판옥선": {
		"bad": [Vector2(-300, -1322), Vector2(300, -1322), Vector2(200, -1240), Vector2(-200, -1240)],
		"good": [Vector2(-250, -1190), Vector2(250, -1190), Vector2(0, -1100)]},
	"four_garrisons_1443/여진 마을": {
		"bad": [Vector2(281, -1105), Vector2(365, -1040), Vector2(365, -1000)],
		"good": [Vector2(100, -980), Vector2(365, -950), Vector2(520, -900)]},
	"mukpodo_garden/늙은 포도 줄기": {
		"bad": [Vector2(100, -980), Vector2(234, -960), Vector2(150, -900), Vector2(380, -920)],
		"good": [Vector2(-300, -900), Vector2(150, -850), Vector2(400, -820)]},
}


func _zone(key: String) -> Array:
	var st := load("res://data/stages/%s.tres" % key.get_slice("/", 0)) as StageTheme
	for z: ZoneData in st.zones:
		if z.title == key.get_slice("/", 1):
			return [st, z, z.walk_area if z.walk_area.size() >= 3 else st.walk_area]
	return []


func test_the_painted_walls_are_out_and_the_floor_stays_in() -> void:
	for key: String in CASES:
		var area: PackedVector2Array = _zone(key)[2]
		for p: Vector2 in CASES[key]["bad"]:
			assert_bool(WalkArea.contains(area, p)).override_failure_message("%s: %s 는 그림에서 디딜 데가 아님" % [key, p]).is_false()
		for p: Vector2 in CASES[key]["good"]:
			assert_bool(WalkArea.contains(area, p)).override_failure_message("%s: %s 는 바닥" % [key, p]).is_true()


## 끝을 따라 밀려도 되돌린 자리가 늘 안이다 (꺾인 문·널다리에서 밖으로 새지 않게).
func test_pushing_out_anywhere_comes_back_inside() -> void:
	for key: String in CASES:
		var area: PackedVector2Array = _zone(key)[2]
		for row: Array in EdgeBank.edge_points(area, 20.0):
			for far: float in [3.0, 40.0]:
				var out: Vector2 = row[0] + (row[1] as Vector2) * far
				var back := WalkArea.clamp_point(area, out)
				assert_bool(WalkArea.contains(area, back)).override_failure_message("%s: %s → %s" % [key, out, back]).is_true()


func test_entries_exits_bosses_and_devices_fit_the_new_edge() -> void:
	for key: String in CASES:
		var row := _zone(key)
		var st: StageTheme = row[0]
		var z: ZoneData = row[1]
		var area: PackedVector2Array = row[2]
		for i in 8:
			var p := z.entry + Vector2.from_angle(TAU * i / 8.0) * HERO_R
			assert_bool(WalkArea.contains(area, p)).override_failure_message("%s 들어서는 자리 %s" % [key, z.entry]).is_true()
		for e in z.exits:
			assert_float(WalkArea.clamp_point(area, e).distance_to(e)).override_failure_message("%s 넘는 자리 %s" % [key, e]).is_less(z.exit_reach * 0.5)
		if key.begins_with("mukpodo"):
			assert_bool(WalkArea.contains(area, z.boss_at)).override_failure_message("묵포도 대장은 바위 앞 바닥에 선다").is_true()
		if z.has_boss_at:  # 누각 계단 위처럼 바깥에 서는 대장도 한 걸음에 들어온다
			assert_float(WalkArea.clamp_point(area, z.boss_at).distance_to(z.boss_at)).override_failure_message("%s 대장 자리" % key).is_less(150.0)
		for h: StageHazardData in z.hazards_in(st):
			if h is BattleEventData or h is PowderKegData:
				continue  # 판에서 걸을 곳 안으로 고른다
			for p in h.places():
				assert_bool(WalkArea.contains(area, Vector2(p.x, p.y))).override_failure_message("%s: %s %s" % [key, h.resource_path.get_file(), p]).is_true()


## 노량 널다리에 내려설 때 한쪽 끝에 붙지 않는다: 끝에 붙으면 밖에 잡힌 등장 자리가 영웅 코앞으로 당겨진다.
func test_the_gangway_landing_is_in_the_middle() -> void:
	var row := _zone("noryang_1598/좌초 대장선")
	var at: Vector2 = (row[1] as ZoneData).entry
	for side: float in [-90.0, 90.0]:
		assert_bool(WalkArea.contains(row[2], at + Vector2(side, 0.0))).override_failure_message("%s" % (at + Vector2(side, 0.0))).is_true()


## 노량: 널다리에서 연 문을 지나 갑판까지 영웅 몸이 지나간다.
func test_the_gangway_runs_through_the_gate_onto_the_deck() -> void:
	var row := _zone("noryang_1598/좌초 대장선")
	var area: PackedVector2Array = row[2]
	var way := PackedVector2Array([(row[1] as ZoneData).entry, Vector2(-110, 940), Vector2(-100, 780), Vector2(-100, 400)])
	for i in way.size() - 1:
		for t in 21:
			var p := way[i].lerp(way[i + 1], t / 20.0)
			for side: float in [-45.0, 45.0]:
				assert_bool(WalkArea.contains(area, p + Vector2(side, 0.0))).override_failure_message("%s" % p).is_true()
