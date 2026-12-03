extends GdUnitTestSuite
## 영웅 효과가 아닌 전투 화면의 기본 도형 11곳을 붓 그림으로 (2026-12-02, build/plan/primitive_shapes_audit.md '그 밖의 전투 화면').
## 화면 전체를 균일하게 덮는 구역 넘기 막(FILL·글자 바탕)은 도형으로 보이지 않아 그대로 둔다.

const PRIMS := ["draw_line(", "draw_circle(", "draw_rect(", "draw_arc(", "draw_polyline(", "draw_colored_polygon(", "draw_polygon("]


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
	for f in ["res://scripts/fx/finale_stamp.gd", "res://scripts/fx/kill_fx.gd", "res://scripts/fx/reward_fx.gd",
			"res://scripts/world/breakable_field.gd", "res://scripts/world/hazards/lane_strike.gd",
			"res://scripts/combat/enemy_status_art.gd", "res://scripts/fx/boss_frenzy_aura.gd"]:
		_no_prims(FileAccess.get_file_as_string(f), f)


func test_draw_parts_have_no_plain_shapes() -> void:
	_no_prims(_between("res://scripts/combat/enemy_art.gd", "func _opening(", "\n## 예고"), "enemy_art opening")
	_no_prims(_between("res://scripts/combat/telegraph_paint.gd", "func _stamp(", "\n## "), "telegraph stamp")
	_no_prims(_between("res://scripts/world/zone_hop_cover.gd", "static func _wipe(", "for j in f.wipe_streaks").replace(
		"c.draw_colored_polygon(pts, f.cover_color)", ""), "hop wipe")
	_no_prims(_between("res://scripts/world/zone_hop_cover.gd", "for j in f.wipe_streaks", "\nstatic func "), "hop wipe streaks")
	_no_prims(_between("res://scripts/world/zone_hop_view.gd", "func _chevrons(", "\n## "), "hop chevrons")
	_no_prims(_between("res://scripts/ui/boss_bar_drawer.gd", "static func _frenzy(", "var now :="), "frenzy marks")
	_no_prims(_between("res://scripts/ui/boss_bar_drawer.gd", "static func _brush_frame(", "\nstatic func "), "frame helper")
	_no_prims(_between("res://scripts/ui/boss_bar_drawer.gd", "var glow := r.grow", "if d.label"), "frenzy glow")
	# 2026-12-03 남은 전투 화면 도형 (primitive_shapes_combat_2026-12-03.md): 과녁 표시·우두머리 발밑 고리·죽음 덩어리·글자 탄 바탕·탄 심.
	_no_prims(_between("res://scripts/combat/enemy_art.gd", "static func _slam_mark(", "
## "), "slam mark")
	_no_prims(_between("res://scripts/combat/boss_ink.gd", "static func draw_ring(", "
## "), "boss foot ring")
	_no_prims(_between("res://scripts/fx/death_fx.gd", "Bit.BLOB:", "Bit.FLASH:"), "death blob")
	_no_prims(FileAccess.get_file_as_string("res://scripts/fx/glyph_backer.gd"), "glyph backer")
	_no_prims(_between("res://scripts/combat/projectile.gd", "Ink.stroke(self, Vector2(-20, 0)", "

"), "projectile core")


## 그리는 중 오류 없이 돈다.
class Painter extends Node2D:
	var calls := 0

	func _draw() -> void:
		TelegraphPaint._stamp(self, Vector2(50, 50), TelegraphStyleData.default(), 1.0, true)
		ZoneHopCover.draw(self, Rect2(0, 0, 100, 200), 0.5, Vector2.UP, load("res://data/stages/zones/zone_hop_feel.tres"), 1.0)
		calls += 1


func test_painter_draws_without_errors() -> void:
	var n: Painter = auto_free(Painter.new())
	add_child(n)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(n.calls).is_greater(0)
