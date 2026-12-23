extends GdUnitTestSuite
## 묵포공 필살의 접히는 종이 (12-23, PilsalPaper): 치는 순간 두 줄까지 다 덮고, 어느 때도 틈 안으로는 안 넘어온다.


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
				for p in _ribs(v, 0, i):
					assert_float(p.dot(dir)).is_less_equal(v.gaps[0] + 0.5)
				for p in _ribs(v, 1, i):
					assert_float(p.dot(dir)).is_greater_equal(v.gaps[1] - 0.5)


func test_last_fold_reaches_the_line_on_the_blow() -> void:
	var v := _paper(Vector2.DOWN)
	var last := v.d.lands.size() - 1
	assert_float(v.turn(last, v._lock)).is_equal_approx(PI, 0.001)
	assert_float(v.turn(last, v._lock * (1.0 - v.d.slam))).is_equal_approx(v.d.hang, 0.01)  # 그 전엔 머리 위에 서 있다
	assert_float(v.d.lands[last]).is_equal(1.0)
	assert_float(v.gaps[0]).is_less(v.d.panel)  # 마지막 폭이 가운데(영웅이 굳은 자리)까지 덮는다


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
