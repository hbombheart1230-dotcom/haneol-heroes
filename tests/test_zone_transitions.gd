extends GdUnitTestSuite
## 전장마다 구역 넘기 연출 (ZoneHopFeel.cover_style·fx)와 만주 세 구역 배색 (사용자 시험판 5).

const MAN := preload("res://data/stages/manchuria_395.tres")


class Canvas extends Control:
	var k := 0.0
	var f: ZoneHopFeel

	func _draw() -> void:
		ZoneHopCover.draw(self, Rect2(Vector2.ZERO, size), k, Vector2.RIGHT, f, 0.5)


func _feel(stage: String) -> ZoneHopFeel:
	return (load("res://data/stages/%s.tres" % stage) as StageTheme).zone_hop


func test_each_stage_has_its_own_cover_style() -> void:
	assert_int(_feel("manchuria_395").cover_style).is_equal(ZoneHopFeel.CoverStyle.FILL)
	assert_int(_feel("gyeongbokgung_1433").cover_style).is_equal(ZoneHopFeel.CoverStyle.GLYPHS)
	assert_int(_feel("chochungdo").cover_style).is_equal(ZoneHopFeel.CoverStyle.BRUSH_WIPE)


func test_manchuria_charge_breaks_planks_without_sea_splash() -> void:
	var f := _feel("manchuria_395")
	assert_object(f.fx.takeoff_vfx).is_not_null()
	assert_int(f.fx.splash_at.size()).is_equal(0)
	assert_float(f.rise_height).is_less(60.0)  # 뛰지 않고 부수며 지나감


func test_hop_stays_within_two_seconds() -> void:
	for s in ["manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		var f := _feel(s)
		assert_float(f.approach_max + f.rise_time + f.cover_time + f.land_time).is_less(2.0)


func test_cover_styles_draw_without_error() -> void:
	for s in ["manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		var c: Canvas = auto_free(Canvas.new())
		c.size = Vector2(800, 600)
		c.f = _feel(s)
		c.k = 0.6
		add_child(c)
		c.queue_redraw()
		await get_tree().process_frame
		assert_bool(is_instance_valid(c)).is_true()


func test_manchuria_zones_differ_in_colour_and_no_red_wash() -> void:
	var seen := {}
	for z: ZoneData in MAN.zones:
		assert_object(z.look).is_not_null()
		seen[z.look.light_tint] = true
		assert_bool(z.wash.r > 0.8 and z.wash.g < 0.35 and z.wash.b < 0.35).is_false()  # 붉은 인주 금지
	assert_int(seen.size()).is_equal(3)
	assert_float(MAN.zones[2].wash.b).is_greater(MAN.zones[2].wash.g)  # 본진은 짙은 보라
