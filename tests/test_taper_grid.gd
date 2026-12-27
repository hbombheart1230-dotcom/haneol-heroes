extends GdUnitTestSuite
## 폭이 급히 바뀌는 띠(세종 별 꼬리)의 그림 결이 톱니로 꺾이지 않는다 (12-28). 그림 결이 놓여야 할 자리와 실제 세모 안 자리의 차이를 잰다.


func test_cells_only_where_the_width_jumps() -> void:
	assert_int(TaperGrid.cells(40.0, 40.0)).is_equal(1)
	assert_int(TaperGrid.cells(40.0, 43.0)).is_equal(1)
	assert_int(TaperGrid.cells(0.0, 64.0)).is_equal(4)
	assert_int(TaperGrid.cells(0.0, 9000.0)).is_equal(TaperGrid.MOST)


## 예전처럼 세모 둘이면 수십 px 어긋나던 결이 2px 안으로. 바깥 네 점은 그대로.
func test_grain_stays_in_place() -> void:
	var pts := PackedVector2Array([Vector2(0, -6), Vector2(0, 6), Vector2(30, -110), Vector2(30, 110)])
	var uvs := PackedVector2Array([Vector2(0, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)])
	var cols := PackedColorArray([Color.WHITE, Color.WHITE, Color.RED, Color.RED])
	var was := _off(pts, uvs, PackedInt32Array([0, 1, 2, 1, 3, 2]))
	var idx := PackedInt32Array()
	TaperGrid.join(pts, uvs, cols, idx, 0, 2)
	assert_float(was).is_greater(20.0)
	assert_float(_off(pts, uvs, idx)).is_less(2.0)
	assert_vector(pts[0]).is_equal(Vector2(0, -6))
	assert_vector(pts[3]).is_equal(Vector2(30, 110))
	assert_int(cols.size()).is_equal(pts.size())
	assert_int(uvs.size()).is_equal(pts.size())


## 세종의 별 꼬리(StarThread): 고른 선은 예전과 같은 세모, 꼬리는 폭이 급한 마디만 잘게 (세모 수의 끝을 못박는다).
func test_star_thread_splits_only_the_tail() -> void:
	var even := StarThread.new()
	even.line(PackedVector2Array([Vector2.ZERO, Vector2(20, 0), Vector2(40, 0)]), 20.0, Color.WHITE)
	assert_int(even._pts.size()).is_equal(6)
	assert_array(Array(even._idx)).is_equal([0, 1, 2, 1, 3, 2, 2, 3, 4, 3, 5, 4])
	for row: Array in [[MeteorFormData.get_default().rain_tail_px, 6, 40], [MeteorFormData.get_default().dive_tail_px * 0.6, 8, 70]]:
		var way := PackedVector2Array()
		for q: int in row[1]:
			way.append(Vector2(0, -12.0 * q))
		var tail := StarThread.new()
		tail.line(way, row[0], Color.WHITE, true)
		tail.dot(Vector2.ZERO, 8.0, 1.0)  # 같은 묶음에 이어 그려도 번호가 어긋나지 않는다
		assert_int(tail._idx.size() / 3 - 4).is_between((int(row[1]) - 1) * 2 + 1, row[2])
		assert_int(tail._uvs.size()).is_equal(tail._pts.size())
		assert_int(tail._cols.size()).is_equal(tail._pts.size())
		for i in tail._idx:
			assert_int(i).is_less(tail._pts.size())


## 세모마다 가운데 점에서 그림 세로 자리 v가 있어야 할 높이(그 x의 폭 × (v − 0.5))와 얼마나 다른가 (px).
static func _off(pts: PackedVector2Array, uvs: PackedVector2Array, idx: PackedInt32Array) -> float:
	var worst := 0.0
	for t in idx.size() / 3:
		var p := (pts[idx[t * 3]] + pts[idx[t * 3 + 1]] + pts[idx[t * 3 + 2]]) / 3.0
		var v := (uvs[idx[t * 3]].y + uvs[idx[t * 3 + 1]].y + uvs[idx[t * 3 + 2]].y) / 3.0
		var w := lerpf(12.0, 220.0, p.x / 30.0)
		worst = maxf(worst, absf(p.y - w * (v - 0.5)))
	return worst
