extends GdUnitTestSuite
## 영웅 효과 9곳을 붓 그림으로 (2026-11-20 사용자 규칙: 영웅 효과에 기본 도형 없음, 12-02 훑기 build/plan/primitive_shapes_audit.md):
## 모으기 겨눔(길·원·별자리), 번개, 띠, 막기 고리, 받아치기, 순신 물결 탄, 금빛 꾸밈 고리.

const PRIMS := ["draw_line(", "draw_circle(", "draw_rect(", "draw_arc(", "draw_polyline(", "draw_colored_polygon("]


func _no_prims(src: String, what: String) -> void:
	for p in PRIMS:
		assert_bool(src.contains(p)).override_failure_message("%s has %s" % [what, p]).is_false()


func _between(path: String, from: String, to: String) -> String:
	var s := FileAccess.get_file_as_string(path)
	var i := s.find(from)
	assert_int(i).override_failure_message("%s: %s" % [path, from]).is_greater_equal(0)
	var j := s.find(to, i + from.length())
	return s.substr(i, (j if j > i else s.length()) - i)


func test_whole_files_have_no_plain_shapes() -> void:
	for f in ["res://scripts/skills/charge_aim.gd", "res://scripts/player/player_guard.gd"]:
		_no_prims(FileAccess.get_file_as_string(f), f)


func test_draw_parts_have_no_plain_shapes() -> void:
	_no_prims(_between("res://scripts/fx/fx_layer.gd", "\"bolt\":", "\"number\":"), "fx_layer bolt/ribbon")
	_no_prims(_between("res://scripts/fx/parry_slash.gd", "func _draw()", "\nfunc "), "parry_slash _draw")
	_no_prims(_between("res://scripts/combat/projectile.gd", "if wave_style:", "return"), "projectile wave")
	_no_prims(_between("res://scripts/fx/vfx_decals.gd", "func _draw_rings()", "\nfunc "), "vfx_decals rings")


## 붓 그림 그리기 도우미: 그리는 중 오류 없이 돈다 (짧은 마디·투명은 건너뜀).
class Canvas extends Node2D:
	var calls := 0

	func _draw() -> void:
		InkPaint.along(self, InkPaint.STROKE, Vector2.ZERO, Vector2(100, 0), 20.0, Color.BLACK)
		InkPaint.along(self, InkPaint.STROKE, Vector2.ZERO, Vector2(0.1, 0), 20.0, Color.BLACK)  # 너무 짧음
		InkPaint.path(self, InkPaint.STREAK, PackedVector2Array([Vector2.ZERO, Vector2(50, 20), Vector2(90, -10)]), 8.0, Color.WHITE)
		InkPaint.stamp(self, InkPaint.CRESCENT, Vector2(10, 10), 0.5, Vector2(40, 40), Color(1, 1, 1, 0))  # 투명
		InkPaint.ring(self, Vector2.ZERO, 30.0, Color.BLACK)
		calls += 1


func test_helpers_draw() -> void:
	var c := Canvas.new()
	add_child(auto_free(c))
	c.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(c.calls).is_greater(0)
	for t: Texture2D in [InkPaint.STROKE, InkPaint.SPLAT, InkPaint.CRESCENT, InkPaint.BRUSH_RING]:
		assert_object(t).is_not_null()
