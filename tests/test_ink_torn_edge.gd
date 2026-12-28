extends GdUnitTestSuite
## 등장 그림의 곧은 잘림 (12-28): 몸이 그림 끝에 닿은 자리는 자료(BossIntroData.cut)에 적혀 있고, 그 자리만 고르지 않게 끊긴다.
## 끝에 닿지 않고 온전히 끝난 머리·삿갓은 그대로여야 한다 (독립 검토 12-28: 12칸 안을 잘린 것으로 쳐 멀쩡한 머리 다섯이 깎였다).

const NEAR := 2  # 끝에서 이 칸 안에 몸이 있으면 잘린 것
const RUN := 24  # 이만큼 이어지면 적혀 있어야 한다


func _intros() -> Array[BossIntroData]:
	var out: Array[BossIntroData] = []
	for f in ResourceLoader.list_directory("res://data/enemies/intro"):
		var d := load("res://data/enemies/intro/" + f) as BossIntroData
		if d and d.art:
			out.append(d)
	return out


## 변 side를 따라 i째 줄이 끝에 닿았나.
func _touch(img: Image, side: int, i: int) -> bool:
	var w := img.get_width()
	var h := img.get_height()
	for k in NEAR:
		var at: Vector2i = {1: Vector2i(k, i), 2: Vector2i(i, k), 4: Vector2i(w - 1 - k, i), 8: Vector2i(i, h - 1 - k)}[side]
		if img.get_pixelv(at).a > 0.5:
			return true
	return false


func test_spans_match_where_the_body_touches_the_edge() -> void:
	var all := _intros()
	assert_int(all.size()).is_greater(40)
	var spans := 0
	for d in all:
		var img := d.art.get_image()
		if img.is_compressed():
			img.decompress()
		for side in [1, 2, 4, 8]:
			var n := img.get_height() if side in [1, 4] else img.get_width()
			var mine: Array = Array(d.cut).filter(func(s: Vector3) -> bool: return int(s.x) == side)
			var run := 0
			var hits := {}
			for i in n:
				if not _touch(img, side, i):
					run = 0
					continue
				var inside := false
				for s: Vector3 in mine:
					if i >= s.y * n - 1.0 and i <= s.z * n + 1.0:
						hits[s] = true
						inside = true
				run = 0 if inside else run + 1
				if run >= RUN:
					break
			assert_int(run).override_failure_message("%s 변 %d: 잘린 자리가 cut에 없음" % [d.resource_path, side]).is_less(RUN)
			assert_int(hits.size()).override_failure_message("%s 변 %d: 닿지 않은 자리가 cut에 있음" % [d.resource_path, side]).is_equal(mine.size())
			spans += mine.size()
	assert_int(spans).is_greater(30)


func test_only_the_touching_span_ends_and_it_ends_uneven() -> void:
	var span := Vector3(InkTornEdge.RIGHT, 0.4, 0.8)
	var r := InkTornEdge.reach(span)
	var e := InkTornEdge.ends(span, 7)
	assert_float(e[r.x]).is_equal(0.0)  # 돌아온 자리부터 온전
	assert_float(e[r.y]).is_equal(0.0)
	var seen := {}
	for s in InkTornEdge.STRANDS + 1:
		assert_float(e[s]).is_less(1.0)
		if s > r.x + InkTornEdge.PAD and s < r.y - InkTornEdge.PAD:
			assert_float(InkTornEdge.tone(e[s], 0.0).y).is_equal(0.0)  # 닿은 자리의 바로 끝은 안 보인다
			seen[snappedf(e[s], 0.1)] = true
	assert_int(seen.size()).is_greater(3)
	assert_vector(InkTornEdge.tone(0.5, 1.0)).is_equal(Vector2.ONE)
	assert_vector(InkTornEdge.tone(0.0, 0.0)).is_equal(Vector2.ONE)


func test_mesh_covers_whole_art_once_and_leaves_the_rest_alone() -> void:
	var depth := BossIntroFeel.get_default().torn_depth
	for d in _intros():
		if d.cut.is_empty():
			continue
		var m := InkTornEdge.mesh_of(d.art.resource_path, d.cut, depth)
		assert_object(InkTornEdge.mesh_of(d.art.resource_path, d.cut, depth)).is_same(m)
		var a := m.surface_get_arrays(0)
		var pts: PackedVector2Array = a[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var cols: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var area := 0.0
		for i in range(0, idx.size(), 3):
			area += absf((pts[idx[i + 1]] - pts[idx[i]]).cross(pts[idx[i + 2]] - pts[idx[i]])) * 0.5
		assert_float(area).is_equal_approx(1.0, 0.001)
		for i in pts.size():
			if not uvs[i].is_equal_approx(pts[i]):
				fail("UV가 자리와 다름 %s" % d.resource_path)
			if pts[i].distance_to(Vector2(0.5, 0.5)) < 0.3 and cols[i] != Color.WHITE:
				fail("가운데가 바뀜 %s %s" % [d.resource_path, pts[i]])


## 판 시작 예열이 이 판 우두머리들의 등장 자료를 빠짐없이 모은다 (등장하는 순간에 그물을 만들면 멈칫한다).
func test_warmup_collects_every_boss_intro_of_each_stage() -> void:
	for id in ["hansan_1592", "yodong_402", "mukpodo_garden", "tsushima_1419"]:
		var stage := load("res://data/stages/%s.tres" % id) as StageTheme
		var got: Array = FxWarmup.collect([stage])["intros"]
		for d in TextWarm.bosses(stage):
			if d.intro:
				assert_bool(got.has(d.intro)).override_failure_message("%s: %s 등장 자료가 예열에서 빠짐" % [id, d.display_name]).is_true()
