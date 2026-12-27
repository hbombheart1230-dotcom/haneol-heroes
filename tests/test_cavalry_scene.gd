extends GdUnitTestSuite
## 만주 고구려 기병 돌격 (33): 자료가 앞뒤 맞음(말 수·시트 줄·판정 획), 말마다 다른 걸음·크기·빠르기, 쐐기 모양(앞 셋 좁고 뒤로 넓게), 그림 조각 묶음(SetPieceBatch).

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
	for k: String in ["dust_per_horse", "dust_life", "dust_size", "dust_tint", "trail_puffs", "trail_life", "trail_width", "trail_tint", "lance_len", "lance_color", "shake", "hop", "horse_rows"]:
		assert_bool(k in d).override_failure_message("그림이 쓰는 항목 없음: " + k).is_true()  # (그림 코드가 읽는 이름이 자료에 있어야: 없으면 장면이 열릴 때 오류)
	assert_float(d.dust_life).is_between(0.2, 0.8)
	assert_float(d.trail_life).is_less_equal(0.6)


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
	var b := SetPieceBatch.new()
	b.open()
	b.quad(Vector2(10, 10), Vector2(8, 8), 0.5, Color.WHITE)
	b.strip(PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(20, 2)]), PackedFloat32Array([2, 2, 1]), PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE]))
	assert_int(b._idx.size()).is_equal(6 + 12)
	assert_int(b._pts.size()).is_equal(4 + 6)


## 쓸기에 맞은 졸병만 영웅 타 기억을 건너뛴다 (HitBlow.mine): 표시가 없는 졸병은 그대로 영웅 타를 따라야 한다.
func test_blow_mark_skips_hero_hit_memory_only_while_it_is_set() -> void:
	var e: Enemy = auto_free(preload("res://scenes/enemy.tscn").instantiate())
	e.data = preload("res://data/enemies/waegun_soldier.tres")
	add_child(e)
	HitBlow.clear()
	assert_bool(HitBlow.mine(e)).is_true()
	e.set_meta(EnemyDamage.BLOW, Vector2.RIGHT)
	assert_bool(HitBlow.mine(e)).is_false()
	e.remove_meta(EnemyDamage.BLOW)
	assert_bool(HitBlow.mine(e)).is_true()
