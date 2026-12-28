extends GdUnitTestSuite
## 등장 그림의 곧은 잘림 (12-28): 그림 끝에 몸이 닿은 변은 자료(BossIntroData.cut)에 적혀 있고, 그 변만 고르지 않게 끊긴다.

const NEAR := 12  # 끝에서 이 칸 안
const SHARE := 0.03  # 변의 이만큼이 몸이면 잘린 것


func _intros() -> Array[BossIntroData]:
	var out: Array[BossIntroData] = []
	for f in ResourceLoader.list_directory("res://data/enemies/intro"):
		var d := load("res://data/enemies/intro/" + f) as BossIntroData
		if d and d.art:
			out.append(d)
	return out


## 변마다 몸이 닿은 몫 [왼, 위, 오른, 아래].
func _touch(img: Image) -> Array[float]:
	var w := img.get_width()
	var h := img.get_height()
	var n: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for i in range(0, h, 4):
		n[0] += 4.0 / h if _any(img, Vector2i(0, i), Vector2i.RIGHT) else 0.0
		n[2] += 4.0 / h if _any(img, Vector2i(w - 1, i), Vector2i.LEFT) else 0.0
	for i in range(0, w, 4):
		n[1] += 4.0 / w if _any(img, Vector2i(i, 0), Vector2i.DOWN) else 0.0
		n[3] += 4.0 / w if _any(img, Vector2i(i, h - 1), Vector2i.UP) else 0.0
	return n


func _any(img: Image, at: Vector2i, step: Vector2i) -> bool:
	for k in NEAR:
		if img.get_pixelv(at + step * k).a > 0.5:
			return true
	return false


func test_every_cut_side_is_marked() -> void:
	var all := _intros()
	assert_int(all.size()).is_greater(40)
	for d in all:
		var img := d.art.get_image()
		if img.is_compressed():
			img.decompress()
		var touch := _touch(img)
		for i in 4:
			var marked := d.cut & (1 << i) != 0
			if touch[i] > SHARE + 0.01:
				assert_bool(marked).override_failure_message("%s 변 %d: 몸이 %.2f 닿았는데 cut에 없음" % [d.resource_path, i, touch[i]]).is_true()
			elif touch[i] < SHARE - 0.01:
				assert_bool(marked).override_failure_message("%s 변 %d: 닿지 않았는데 cut에 있음" % [d.resource_path, i]).is_false()


func test_cut_side_ends_uneven_and_rest_stays() -> void:
	var n := InkTornEdge.bands(BossIntroFeel.get_default().torn_depth)
	var s := InkTornEdge.STRANDS
	var ends := {}
	for y in s + 1:
		assert_float(InkTornEdge.tone(InkTornEdge.RIGHT, n, 7, s, y).y).is_equal(0.0)  # 바로 끝은 안 보인다
		assert_vector(InkTornEdge.tone(InkTornEdge.RIGHT, n, 7, s - n.x, y)).is_equal(Vector2.ONE)  # 띠 안쪽부터 그대로
		assert_vector(InkTornEdge.tone(InkTornEdge.RIGHT, n, 7, 0, y)).is_equal(Vector2.ONE)  # 닿지 않은 왼쪽
		var x := 1
		while InkTornEdge.tone(InkTornEdge.RIGHT, n, 7, s - x, y).y < 0.5:
			x += 1
		ends[x] = true
	assert_int(ends.size()).is_greater(5)  # 가닥마다 끊기는 자리가 다르다 (곧은 줄이 아님)


func test_mesh_covers_whole_art_once() -> void:
	for cut in [1, 6, 7, 15]:
		var m := InkTornEdge.mesh_of(cut, 0.18, 3)
		assert_object(InkTornEdge.mesh_of(cut, 0.18, 3)).is_same(m)
		var a := m.surface_get_arrays(0)
		var pts: PackedVector2Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var area := 0.0
		for i in range(0, idx.size(), 3):
			area += absf((pts[idx[i + 1]] - pts[idx[i]]).cross(pts[idx[i + 2]] - pts[idx[i]])) * 0.5
		assert_float(area).is_equal_approx(1.0, 0.001)
