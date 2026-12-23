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
	for s: float in [-1.0, -0.4, 0.0, 0.7, 1.0]:
		_rib(v, side, i, s, at)
	return at


## shaders/pilsal_paper.gdshaderinc의 fold_at과 같은 셈 (셰이더는 시험에서 못 돌리므로) — 바꾸면 함께 바꾼다.
func _rib(v: PilsalPaper, side: int, i: int, s: float, at: PackedVector2Array) -> void:
	var d := v.d
	var out := v.out_of(side)
	var far := absf(s) if side == 2 else (s + 1.0) * 0.5
	var th := v.turn(i, v._t - far * d.spread * v._lock)
	var deep := d.panel * (d.lands.size() - i)
	var high := 0.0
	var step := d.panel / PilsalPaper.CROSS
	for j in PilsalPaper.CROSS + 1:
		var a := clampf(th + v._bend[i] * (float(j) / PilsalPaper.CROSS - 0.2) * 1.4, -0.1, PI + 0.3)
		if j > 0:
			deep += cos(a) * step
			high = maxf(high + sin(a) * step, 0.0)
		var p := v.line_of(side) + out * deep + Vector2(0.0, -high * d.lift)
		p -= out * minf((p - v.line_of(side)).dot(out), 0.0)
		at.append(p + v.along_of(side) * s * d.length * 0.5)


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


## 그물은 한 번만 만들고, 자리 부호를 풀면 장 셋 × 폭 넷이 다 있다. 폭 수는 셰이더(LAST)와 같다.
func test_meshes_are_built_once_and_coded() -> void:
	assert_object(PilsalPaper.meshes()[0]).is_same(PilsalPaper.meshes()[0])
	assert_int(PilsalPaper.DATA.lands.size()).is_equal(4)
	assert_str(FileAccess.get_file_as_string("res://shaders/pilsal_paper.gdshaderinc")).contains("const int LAST = 3;")
	var tris := 0
	for mesh in PilsalPaper.meshes():
		tris += (mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var seen := {}
		for p: Vector2 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var side := floori((p.x + 2.0) / 4.0)
			var i := floori((p.y + 1.0) / 4.0)
			assert_float(absf(p.x - side * 4.0)).is_less(1.1)
			assert_float(p.y - i * 4.0).is_between(-0.1, 1.1)
			seen[Vector2i(side, i)] = true
		assert_int(seen.size()).is_equal(12)
	assert_int(tris).is_less(10000)  # 폰에서 한 틀에 그리는 조각 (S20 12-23)
