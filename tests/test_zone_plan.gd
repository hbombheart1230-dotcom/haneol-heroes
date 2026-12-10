extends GdUnitTestSuite
## 구역 차례 (ZonePlan): 어느 물결을 깨면 넘어가는지, 마지막 구역, 한산 데이터.


func _zone(waves: int, title: String = "") -> ZoneData:
	var z := ZoneData.new()
	z.waves = waves
	z.title = title
	return z


func test_single_or_no_zone_is_inactive() -> void:
	assert_bool(ZonePlan.new([]).active()).is_false()
	var one: Array[ZoneData] = [_zone(4)]
	var p := ZonePlan.new(one)
	assert_bool(p.active()).is_false()
	assert_bool(p.ends_zone(3)).is_false()


func test_ends_zone_after_its_last_wave_only() -> void:
	var list: Array[ZoneData] = [_zone(2, "a"), _zone(2, "b"), _zone(0, "c")]
	var p := ZonePlan.new(list)
	assert_bool(p.ends_zone(0)).is_false()
	assert_bool(p.ends_zone(1)).is_true()
	assert_object(p.advance()).is_same(list[1])
	assert_bool(p.ends_zone(1)).is_false()  # 이미 넘어온 구역의 끝은 다시 세지 않는다
	assert_bool(p.ends_zone(2)).is_false()
	assert_bool(p.ends_zone(3)).is_true()  # 마지막 물결 뒤 → 우두머리 구역으로
	p.advance()
	assert_bool(p.ends_zone(3)).is_false()  # 마지막 구역에서는 넘어가지 않는다
	assert_object(p.advance()).is_null()


func test_prompt_falls_back_to_next_title() -> void:
	var list: Array[ZoneData] = [_zone(1, "a"), _zone(1, "왜 적선")]
	var p := ZonePlan.new(list)
	assert_str(p.prompt()).is_equal("왜 적선 쪽으로 내닫기")
	list[0].prompt = "적선으로 내닫기"
	assert_str(p.prompt()).is_equal("적선으로 내닫기")


func test_hansan_zones_cover_all_waves() -> void:
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	assert_int(st.zones.size()).is_equal(3)
	var n := 0
	for z in st.zones:
		n += z.waves
	assert_int(n).is_equal(st.waves.waves.size())  # 구역 물결 수 합 = 무대 물결 수 (우두머리는 마지막 구역)
	for z in st.zones:  # 배 세 척 · 물결 둘씩 (사용자 확정: 판옥선 → 왜 중형선 → 왜 대장선, 물결 6 + 우두머리)
		assert_int(z.waves).is_equal(2)
		var area: PackedVector2Array = z.walk_area if z.walk_area.size() >= 3 else st.walk_area
		assert_bool(WalkArea.clamp_point(area, z.entry).is_equal_approx(z.entry)).is_true()  # 내려앉을 자리는 그 배의 걸을 수 있는 곳 안
		if z.background_path != "":
			assert_bool(ResourceLoader.exists(z.background_path)).override_failure_message(z.background_path).is_true()
	for i in st.zones.size() - 1:  # 마지막 배 말고는 넘어갈 난간 자리가 있다
		assert_bool(st.zones[i].exits.is_empty()).is_false()


## 경복궁 세 구역 (0.4.3, 한산과 같은 틀): 궁문 앞 길 → 경복궁 마당 → 월대, 물결 둘씩 + 월대 우두머리.
## 넘어가는 자리·내려앉을 자리·우두머리 자리가 그 구역 걸을 수 있는 곳 안.
func test_gyeongbokgung_zones_cover_all_waves() -> void:
	var st := load("res://data/stages/gyeongbokgung_1433.tres") as StageTheme
	assert_int(st.zones.size()).is_equal(3)
	var n := 0
	for z in st.zones:
		assert_int(z.waves).is_equal(2)
		n += z.waves
		var area: PackedVector2Array = z.walk_area if z.walk_area.size() >= 3 else st.walk_area
		assert_bool(WalkArea.clamp_point(area, z.entry).is_equal_approx(z.entry)).override_failure_message(z.title).is_true()
		for e in z.exits:
			assert_bool(WalkArea.clamp_point(area, e).is_equal_approx(e)).override_failure_message("%s exit %s" % [z.title, e]).is_true()
		if z.has_boss_at:
			assert_bool(WalkArea.clamp_point(area, z.boss_at).is_equal_approx(z.boss_at)).override_failure_message(z.title).is_true()
		if z.background_path != "":
			assert_bool(ResourceLoader.exists(z.background_path)).override_failure_message(z.background_path).is_true()
			assert_object(z.look).override_failure_message(z.title).is_not_null()  # 구역마다 색이 다르게
	assert_int(n).is_equal(st.waves.waves.size())
	assert_bool(st.zones[-1].has_boss_at).is_true()
	for i in st.zones.size() - 1:
		assert_bool(st.zones[i].exits.is_empty()).is_false()
	assert_object(st.zone_hop).is_not_null()  # 배가 아니라 물보라 없는 뜀·착지
	assert_object(st.zone_hop.fx.splash_vfx).is_null()


## 한산 말고 구역을 들인 전장도 같은 틀: 구역 셋·물결 둘씩 (합 = 무대 물결 수), 내릴 자리·우두머리 자리는 걸을 곳 안, 그림 있음.
func test_manchuria_zones_follow_the_hansan_frame() -> void:
	var st := load("res://data/stages/manchuria_395.tres") as StageTheme
	assert_int(st.zones.size()).is_equal(3)  # 벌판 → 목책 방어선 → 적 본진
	var n := 0
	for z in st.zones:
		assert_int(z.waves).is_equal(2)
		n += z.waves
		var area: PackedVector2Array = z.walk_area if z.walk_area.size() >= 3 else st.walk_area
		assert_bool(WalkArea.clamp_point(area, z.entry).is_equal_approx(z.entry)).override_failure_message(z.title).is_true()
		if z.background_path != "":
			assert_bool(ResourceLoader.exists(z.background_path)).override_failure_message(z.background_path).is_true()
	assert_int(n).is_equal(st.waves.waves.size())
	for i in st.zones.size() - 1:
		assert_bool(st.zones[i].exits.is_empty()).is_false()
		for e in st.zones[i].exits:  # 넘어가는 난간 자리는 그 구역 걸을 곳 가까이 (내달려 닿는다)
			var area: PackedVector2Array = st.zones[i].walk_area if st.zones[i].walk_area.size() >= 3 else st.walk_area
			assert_float(WalkArea.clamp_point(area, e).distance_to(e)).is_less(60.0)
	var last: ZoneData = st.zones[st.zones.size() - 1]
	assert_bool(last.has_boss_at).is_true()  # 우두머리는 마지막 구역, 걸을 곳 안
	assert_bool(WalkArea.clamp_point(last.walk_area, last.boss_at).is_equal_approx(last.boss_at)).is_true()
	for z in st.zones.slice(1):  # 구역마다 바닥 색이 다르다
		assert_object(z.look).is_not_null()
		assert_bool(z.look != st.look).is_true()
	assert_bool(st.zones[1].look.light_tint != st.zones[2].look.light_tint).is_true()


func test_hop_needs_rail_reach_and_direction() -> void:
	var z := _zone(1, "a")
	z.exits = PackedVector2Array([Vector2(0, -1000), Vector2(400, -1000)])
	z.exit_reach = 300.0
	var list: Array[ZoneData] = [z, _zone(1, "b")]
	var p := ZonePlan.new(list)
	assert_vector(p.nearest_exit(Vector2(350, -800))).is_equal(Vector2(400, -1000))
	assert_bool(p.is_hop_dash(Vector2(0, -800), Vector2.UP, 50.0)).is_true()  # 가까이서 난간 쪽으로
	assert_bool(p.is_hop_dash(Vector2(0, -800), Vector2.DOWN, 50.0)).is_false()  # 반대로
	assert_bool(p.is_hop_dash(Vector2(0, 0), Vector2.UP, 50.0)).is_false()  # 너무 멀다 (exit_reach 밖)
	z.exits = PackedVector2Array()  # 난간 자리가 없으면 exit_dir 쪽 아무 데서나
	assert_bool(p.is_hop_dash(Vector2(0, 0), Vector2.UP, 50.0)).is_true()
