extends GdUnitTestSuite
## 긴 내닫기 바닥 자국은 붓 그림만 (2026-12-02 사용자 시험판 11: "너무 네모야, 붓획처럼"; 2026-11-20 규칙: 영웅 효과에 기본 도형 없음).
## 곧은 선·동그라미·네모 그리기 호출이 없고, 그림은 데이터(WalkChargeData)에 있다. 빨강 없음.

const FILES := ["res://scripts/fx/long_dash_fx.gd", "res://scripts/fx/walk_charge_tail.gd"]


func test_no_plain_shapes() -> void:
	for f in FILES:
		var src := FileAccess.get_file_as_string(f)
		for call in ["draw_line(", "draw_circle(", "draw_rect(", "draw_arc(", "draw_polyline(", "draw_colored_polygon("]:
			assert_bool(src.contains(call)).override_failure_message("%s has %s" % [f, call]).is_false()


func test_brush_textures_are_data_and_not_red() -> void:
	var d := load("res://data/feel/walk_charge.tres") as WalkChargeData
	for t: Texture2D in [d.trail_tex, d.core_tex, d.ghost_tex, d.splash_tex, d.tail_tex]:
		assert_object(t).is_not_null()
	for c: Color in [d.trail_ink, d.trail_gold, d.ink, d.glow]:
		assert_bool(c.r > 0.6 and c.g < 0.35 and c.b < 0.35).override_failure_message("red %s" % c).is_false()


## 끝난 긴 내닫기 자국이 그려지는 동안 그리기가 돈다 (그림 한 장씩, 오류 없음).
func test_trail_draws_after_a_long_dash() -> void:
	var fx := LongDashFx.new()
	add_child(auto_free(fx))
	var w := WalkCharge.new()
	fx._walk = w
	fx._from = Vector2(-200, 0)
	fx._to = Vector2(300, 40)
	fx._t = 0.1
	fx.queue_redraw()
	await get_tree().process_frame
	assert_float(fx._t).is_less(w.data.trail_life)
