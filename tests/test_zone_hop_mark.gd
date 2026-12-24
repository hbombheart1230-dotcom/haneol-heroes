extends GdUnitTestSuite
## 구역 넘기 표시 먹 붓 그림 (ZoneHopMark, ZoneHopMarkData): 무대마다 붓 발자국 + 그 땅에 맞는 끝 획, 그림이 오류 없이 그려진다.


const STAGES := {
	"hansan_1592": ZoneHopMarkData.Spot.WAVES,
	"manchuria_395": ZoneHopMarkData.Spot.DUST,
	"gyeongbokgung_1433": ZoneHopMarkData.Spot.STAIRS,
	"chochungdo": ZoneHopMarkData.Spot.GRASS,
}


func _feel_of(id: String) -> ZoneHopFeel:
	var st := load("res://data/stages/%s.tres" % id) as StageTheme
	return st.zone_hop if st.zone_hop else ZoneHop.default_feel()


func test_every_zoned_stage_uses_brush_steps_with_its_ground_stroke() -> void:
	for id: String in STAGES:
		var m := _feel_of(id).mark
		assert_object(m).override_failure_message(id).is_not_null()
		assert_int(m.look).override_failure_message(id).is_equal(ZoneHopMarkData.Look.STEPS)
		assert_int(m.spot).override_failure_message(id).is_equal(STAGES[id])


## 붉은 인주(적 위험 전용) 계열을 쓰지 않는다 (r ≥ 0.6, g ≤ 0.35, b ≤ 0.3).
func test_no_seal_red_in_mark_colors() -> void:
	for id: String in STAGES:
		var m := _feel_of(id).mark
		for c: Color in [m.stroke_color, m.core_color, m.spot_color, m.flag_color]:
			assert_bool(c.r >= 0.6 and c.g <= 0.35 and c.b <= 0.3).override_failure_message("%s %s" % [id, c]).is_false()


## 모든 그림새·끝 획을 난간 있음/없음으로 그려 본다 (오류·멈춤 없이, 빈 글이면 띠 없음).
func test_every_look_and_spot_draws() -> void:
	var view: ZoneHopView = auto_free(ZoneHopView.new())
	add_child(view)
	var feel := ZoneHopFeel.new()
	feel.mark = ZoneHopMarkData.new()
	for look in ZoneHopMarkData.Look.values():
		for spot in ZoneHopMarkData.Spot.values():
			feel.mark.look = look
			feel.mark.spot = spot
			for rail in [Vector2(0, -400), Vector2.INF]:
				view.show_arrow(true, Vector2.ZERO, Vector2.UP, "목책으로 내닫기", feel, rail)
				await get_tree().process_frame
	view.show_arrow(false, Vector2.ZERO, Vector2.UP, "", feel)
	await get_tree().process_frame
	assert_bool(view._on).is_false()
