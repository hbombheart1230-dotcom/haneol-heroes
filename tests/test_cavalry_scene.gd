extends GdUnitTestSuite
## 만주 고구려 기병 돌격 (33): 자료가 앞뒤 맞음(말 수·시트 줄·판정 획), 말마다 다른 걸음·크기·빠르기, 쐐기 모양(앞 셋 좁고 뒤로 넓게), 그림 조각 묶음(CavalryBatch).

const EVENT := preload("res://data/stages/setpieces/manchuria_samjogo.tres")


func _scene() -> CavalrySceneData:
	return EVENT.show.scene as CavalrySceneData


func test_data_is_consistent() -> void:
	var d := _scene()
	var n := 0
	for r in d.rows:
		n += r
	assert_int(n).override_failure_message("쐐기 말 수 = 시트 낱 수").is_equal(d.crowd.count)
	assert_int(d.crowd.cells.x).is_equal(d.crowd.frames)
	for r in d.horse_rows:
		assert_int(r).is_between(0, d.crowd.cells.y - 1)
	assert_object(EVENT.sweep).is_not_null()
	assert_int(EVENT.sweep.strokes.size()).is_equal(1)
	assert_float(EVENT.commander_scale).is_equal(0.5)  # 우두머리 0, 적장 절반은 그대로
	assert_array(d.warm_textures()).is_not_empty()


func test_each_horse_runs_its_own_way() -> void:
	var c := SetPieceCrowd.new(_scene().crowd, _scene().seed_value)
	var cells := {}
	for i in c.d.count:
		cells[c.cell(i, 0.37)] = true
	assert_int(cells.size()).override_failure_message("같은 순간 말마다 다리 칸이 달라야").is_greater_equal(8)
	var scales := {}
	for i in c.d.count:
		scales[snappedf(c.scale[i], 0.001)] = true
		assert_float(c.scale[i]).is_between(0.9, 1.1)
	assert_int(scales.size()).is_greater_equal(10)


func test_wedge_is_tight_at_the_head_and_wide_behind() -> void:
	var d := _scene()
	var widths: Array[float] = []
	for r in d.rows.size():
		widths.append((d.rows[r] - 1) * (d.lane_gap + r * d.lane_grow))
	assert_float(widths[0]).is_equal(0.0)
	for r in range(1, widths.size()):
		assert_float(widths[r]).override_failure_message("줄 %d: 뒤로 갈수록 넓게" % r).is_greater_equal(widths[r - 1])
	assert_int(d.rows[0] + d.rows[1]).is_equal(3)  # 앞 셋


func test_batch_collects_quads_and_strips_into_one_draw() -> void:
	var b := CavalryBatch.new()
	b.open()
	b.quad(Vector2(10, 10), Vector2(8, 8), 0.5, Color.WHITE)
	b.strip(PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(20, 2)]), PackedFloat32Array([2, 2, 1]), PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE]))
	assert_int(b._idx.size()).is_equal(6 + 12)
	assert_int(b._pts.size()).is_equal(4 + 6)
	assert_int(b.flush(self, null)).is_equal(0)
