extends GdUnitTestSuite
## 붓 호(InkPaint.arc)를 눕히고 옮기기 (33): 부르는 쪽의 자리표가 사라져 필살 답 테두리가 대장 발밑에, 눕힌 고리가 동그랗게 그려졌다.


func test_the_arc_sits_on_a_flat_ellipse_around_its_center() -> void:
	var c := Vector2(2000, 1500)
	for i in 12:
		var a := TAU * i / 12.0
		var p := InkPaint.arc_piece(c, 58.0, a, 1.0, 0.6)
		var q := Vector2(p.x, p.y) - c
		assert_float(Vector2(q.x, q.y / 0.6).length()).is_equal_approx(58.0, 0.01)
		var next := InkPaint.arc_piece(c, 58.0, a + 0.01, 1.0, 0.6)
		assert_float(absf(angle_difference((Vector2(next.x, next.y) - Vector2(p.x, p.y)).angle(), p.z))).is_less(0.05)  # 획은 타원을 따라 눕는다


func test_a_round_arc_is_unchanged() -> void:
	var p := InkPaint.arc_piece(Vector2(10, 20), 30.0, 0.7, -1.0, 1.0)
	assert_vector(Vector2(p.x, p.y)).is_equal_approx(Vector2(10, 20) + Vector2.from_angle(0.7) * 30.0, Vector2(0.001, 0.001))
	assert_float(p.z).is_equal_approx(0.7 - PI * 0.5, 0.001)
	assert_float(p.w).is_equal_approx(1.0, 0.0001)


## 부르는 자리 (33): 붓 획(arc·along·path·stamp·tail·brush_fill)은 획마다 자리표를 새로 놓고 끝에 지운다.
## 그래서 먼저 draw_set_transform을 걸고 부르면 자리·각도·납작함이 사라진다 → 모든 스크립트에서 그런 자리가 없어야 한다.
func test_no_caller_relies_on_a_transform_the_brush_erases() -> void:
	var bad := PackedStringArray()
	var seen := [0]
	_scan("res://scripts", bad, seen)
	assert_int(seen[0]).is_greater(20)  # 정말 읽었는지
	assert_array(Array(bad)).is_empty()


func test_the_scan_catches_the_old_mistakes() -> void:
	var old := "func _draw() -> void:\n\tdraw_set_transform(p, 0.0, Vector2(1.0, 0.6))\n\tInkPaint.arc(self, Vector2.ZERO, r)\n"
	assert_array(Array(_mistakes(old, [0]))).has_size(1)
	assert_array(Array(_mistakes(old.replace("(p, 0.0, Vector2(1.0, 0.6))", "(Vector2.ZERO, 0.0, Vector2.ONE)"), [0]))).is_empty()


func _scan(dir: String, bad: PackedStringArray, seen: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			for m in _mistakes(FileAccess.get_file_as_string(dir.path_join(f)), seen):
				bad.append("%s:%s" % [dir.path_join(f), m])
	for d in DirAccess.get_directories_at(dir):
		_scan(dir.path_join(d), bad, seen)


## 자리표를 건 채 붓 획을 부르는 줄 번호들. seen[0] = 붓 획을 부르는 줄 수.
func _mistakes(src: String, seen: Array) -> PackedStringArray:
	var brush := RegEx.create_from_string("InkPaint\\.(arc|along|path|stamp|tail|brush_fill)\\(")
	var put := RegEx.create_from_string("draw_set_transform(_matrix)?\\((.*)\\)")
	var none := RegEx.create_from_string("^(Vector2\\.ZERO(, 0(\\.0)?(, Vector2\\.ONE)?)?|Transform2D\\.IDENTITY|Transform2D\\(\\))$")
	var out := PackedStringArray()
	var held := false
	var n := 0
	for line in src.split("\n"):
		n += 1
		var code := line.get_slice("  #", 0).strip_edges()
		if code.begins_with("func ") or code.begins_with("static func ") or code == "return":
			held = false
		var m := put.search(code)
		if m:
			held = none.search(m.get_string(2)) == null
		elif brush.search(code):
			seen[0] += 1
			if held:
				out.append(str(n))
	return out


## 눕힌 호의 길이도 납작해진 만큼 줄어, 획끼리 벌어지거나 뭉치지 않는다: 획 길이의 합 = 타원 둘레.
func test_flat_arc_pieces_cover_the_ellipse_once() -> void:
	var n := 24
	var step := TAU / n
	var sum := 0.0
	var round_len := 0.0
	var last := Vector2.ZERO
	for i in n + 1:
		var p := InkPaint.arc_piece(Vector2.ZERO, 100.0, step * i, 1.0, 0.6)
		if i > 0:
			round_len += last.distance_to(Vector2(p.x, p.y))
			sum += p.w * 100.0 * step
		last = Vector2(p.x, p.y)
	assert_float(sum).is_equal_approx(round_len, round_len * 0.03)
