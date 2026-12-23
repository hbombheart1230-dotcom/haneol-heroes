extends GdUnitTestSuite
## 묵포공 필살의 접히는 종이 (12-23, PilsalPaper): 치는 순간 세 줄까지 다 덮고, 어느 때도 골목 안으로는 안 넘어온다.


func _paper(dir: Vector2) -> PilsalPaper:
	var v: PilsalPaper = auto_free(PilsalPaper.new())
	v.dir = dir
	add_child(v)
	v.set_process(false)
	return v


func _ribs(v: PilsalPaper, side: int, i: int) -> PackedVector2Array:
	var at := PackedVector2Array()
	var ang := PackedFloat32Array()
	for s: float in [-1.0, -0.4, 0.0, 0.7, 1.0]:
		v.rib(side, i, s, at, ang)
	return at


func test_never_enters_the_gap() -> void:
	for dir: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.from_angle(0.6)]:
		var v := _paper(dir)
		for step in 49:
			v._t = v._lock * step / 48.0
			v._flex(v._lock / 48.0)
			for i in v.d.lands.size():
				for side in 3:
					for p in _ribs(v, side, i):  # 줄 너머(골목 쪽)로 나간 자리가 없다
						assert_float((p - v.line_of(side)).dot(v.out_of(side))).is_greater_equal(-0.5)


## 종이가 닿는 줄이 판정의 줄과 같다: 줄 바로 바깥은 맞고 바로 안쪽은 산다.
func test_lines_are_the_judgement() -> void:
	for dir: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.from_angle(0.6)]:
		var v := _paper(dir)
		for side in 3:
			var at := v.line_of(side) - (dir * (v.d.length * 0.5 - 200.0) if side < 2 else Vector2.ZERO)
			assert_bool(PilsalRange.inside(PilsalRange.Kind.FOLD, Vector2.ZERO, dir, v.exit, at + v.out_of(side) * 4.0, v.size)).is_true()
			assert_bool(PilsalRange.inside(PilsalRange.Kind.FOLD, Vector2.ZERO, dir, v.exit, at - v.out_of(side) * 4.0, v.size)).is_false()


func test_last_fold_reaches_the_line_on_the_blow() -> void:
	var v := _paper(Vector2.DOWN)
	var last := v.d.lands.size() - 1
	assert_float(v.turn(last, v._lock)).is_equal_approx(PI, 0.001)
	assert_float(v.turn(last, v._lock * (1.0 - v.d.slam))).is_equal_approx(v.d.hang, 0.01)  # 그 전엔 머리 위에 서 있다
	assert_float(v.d.lands[last]).is_equal(1.0)
	assert_float(v.exit).is_less(v.d.panel)  # 마지막 폭이 가운데(영웅이 굳은 자리)까지 덮는다


func test_folds_land_one_after_another() -> void:
	var d := PilsalPaperData.new()
	assert_int(d.starts.size()).is_equal(d.lands.size())
	for i in range(1, d.lands.size()):
		assert_float(d.lands[i]).is_greater(d.lands[i - 1] + 0.1)
		assert_float(d.starts[i]).is_less(d.lands[i])


func test_let_go_only_before_the_blow() -> void:
	var v := _paper(Vector2.DOWN)
	v.land(false)
	v.let_go()
	assert_int(v.phase).is_equal(PilsalPaper.Phase.SHUT)
	var w := _paper(Vector2.DOWN)
	w.let_go()
	assert_int(w.phase).is_equal(PilsalPaper.Phase.LEAVE)
