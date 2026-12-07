extends GdUnitTestSuite
## 무대 장치 자리가 구역마다 걸을 곳 안 (0.4.3 구역 건너뛰기: 장치 자리는 전장 좌표라 구역 그림이 바뀌면 난간·목책·연못 위에
## 놓일 수 있다 → ZoneData.hazards로 구역마다 자리를 따로). 엄폐는 몸 원 전체, 불·풀 자리와 포격 줄은 가운데.

const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]
## 몸 원을 볼 때 둘레에서 찍는 점 수.
const RING := 16


func _st(id: String) -> StageTheme:
	return load("res://data/stages/%s.tres" % id) as StageTheme


## 무대마다 (이름, 걸을 곳, 장치 목록): 구역이 있으면 구역마다, 없으면 무대 하나.
func _areas(st: StageTheme) -> Array:
	if st.zones.is_empty():
		return [[String(st.id), st.walk_area, st.hazards]]
	var out := []
	for z: ZoneData in st.zones:
		var area: PackedVector2Array = z.walk_area if z.walk_area.size() >= 3 else st.walk_area
		out.append(["%s/%s" % [st.id, z.title], area, z.hazards_in(st)])
	return out


func _fits(area: PackedVector2Array, p: Vector3) -> bool:
	var c := Vector2(p.x, p.y)
	if not WalkArea.contains(area, c):
		return false
	for i in RING:
		if p.z > 0.0 and not WalkArea.contains(area, c + Vector2.from_angle(TAU * i / RING) * p.z):
			return false
	return true


func test_every_hazard_place_is_inside_its_zone_walk_area() -> void:
	for id in STAGES:
		for entry: Array in _areas(_st(id)):
			for h: StageHazardData in entry[2]:
				if h is BattleEventData or h is PowderKegData:
					continue  # 전장 사건·화약통은 판에서 자리를 고른다 (화면·무리·걸을 곳 안, 12-08)
				assert_int(h.places().size()).override_failure_message("%s %s has no places" % [entry[0], h.resource_path]).is_greater(0)
				for p in h.places():
					assert_bool(_fits(entry[1], p)).override_failure_message("%s: %s at %s" % [entry[0], h.resource_path.get_file(), p]).is_true()


## 구역이 자리를 갈아 끼워도 장치 종류는 무대와 같다 (구역에서 장치가 빠지지 않게).
func test_zone_hazards_keep_the_stage_kinds() -> void:
	for id in STAGES:
		var st := _st(id)
		var kinds := st.hazards.map(func(h: StageHazardData) -> String: return h.get_script().resource_path)
		for z: ZoneData in st.zones:
			var mine := z.hazards_in(st).map(func(h: StageHazardData) -> String: return h.get_script().resource_path)
			assert_array(mine).override_failure_message("%s/%s" % [id, z.title]).contains_exactly_in_any_order(kinds)


## 한산은 세 배 모두 무대 포격 줄 그대로 (구역 자리 없음, 사용자: 지금 자리 그대로 보이게).
func test_hansan_keeps_stage_cannon_rows() -> void:
	var st := _st("hansan_1592")
	for z: ZoneData in st.zones:
		assert_bool(z.hazards.is_empty()).override_failure_message(z.title).is_true()
		assert_array(z.hazards_in(st)).is_equal(st.hazards)


func test_hazards_in_falls_back_to_stage() -> void:
	var st := StageTheme.new()
	var a := CoverData.new()
	st.hazards = [a] as Array[StageHazardData]
	var z := ZoneData.new()
	assert_array(z.hazards_in(st)).is_equal([a])
	var b := GrassData.new()
	z.hazards = [b] as Array[StageHazardData]
	assert_array(z.hazards_in(st)).is_equal([b])
	assert_array(z.hazards_in(null)).is_equal([b])
	assert_array(ZoneData.new().hazards_in(null)).is_empty()
