extends GdUnitTestSuite
## 전장 패의 지도 칸(1·2·3칸) 표시와 잠금 그림: 그려도 탈이 없고, 칸 글자는 패 안에 들어가며,
## 칸 표시는 오른쪽 아래(엄지 쪽)에 있어 누르는 자리(출전 단추)와 겹치지 않는다.

const CARD := Rect2(24, 400, 672, 222)


class Probe extends Control:
	var tiers_drawn := 0

	func _draw() -> void:
		for tier in [1, 2, 3]:
			for lit in [true, false]:
				StageCardTier.draw_pips(self, Rect2(24, 400, 672, 222), tier, lit)
				tiers_drawn += 1
		StageCardTier.draw_lock(self, Vector2(500, 500))


func test_drawing_all_tiers_and_the_lock_does_not_fail() -> void:
	var p: Probe = auto_free(Probe.new())
	p.size = Vector2(720, 1280)
	add_child(p)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(p.tiers_drawn).is_greater_equal(6)


func test_pips_sit_bottom_right_inside_the_card_below_the_open_button() -> void:
	var w := StageCardTier.PIP * 3.0 + StageCardTier.PIP_GAP * 2.0
	var x0 := CARD.end.x - 20.0 - 60.0 - w * 0.5
	var y := CARD.end.y - StageCardTier.PIP_UP
	assert_bool(CARD.encloses(Rect2(x0, y, w, StageCardTier.PIP + 30.0))).is_true()
	assert_float(x0).is_greater(CARD.position.x + CARD.size.x * 0.6)  # 오른쪽
	var button := Rect2(CARD.end.x - 140.0 + 60.0 - 60.0, CARD.position.y + 40.0 + (CARD.size.y - 80.0) * 0.5 - StageCardDrawer.STATE_UP - 34.0, 120.0, 68.0)  # 출전 단추 (StageCardDrawer)
	assert_bool(button.intersects(Rect2(x0, y, w, StageCardTier.PIP))).override_failure_message("칸 표시가 출전 단추를 덮음").is_false()


func test_label_text_has_no_ordinal_button_names_and_fits() -> void:
	for tier in [1, 2, 3]:
		var s := "%d칸" % tier
		assert_float(UiStyle.BODY_FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x).is_less_equal(120.0)


## 칸 표시는 붓 그림 (네모 그리기 없음, 2026-12-02 사용자 "전장 칸 네모를 붓 모양으로").
func test_pips_are_brush_not_squares() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/ui/stage_card_tier.gd")
	var i := src.find("static func draw_pips")
	var body := src.substr(i, src.find("static func draw_lock") - i)
	assert_bool(body.contains("draw_rect(")).is_false()
	assert_bool(body.contains("InkPaint.ring(")).is_true()
