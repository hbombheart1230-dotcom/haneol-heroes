extends GdUnitTestSuite
## 전장 장치의 새 그림 (33): 화약 터짐(StageBlastFx)과 울돌목 물살(LaneCurrentFx)이 판정 넓이만큼, 정해진 그리기 수로 뜨고 스스로 없어진다.

const KEG := preload("res://data/stages/hazards/tsushima_keg.tres")
const SHELLS := ["noryang_fire_arrows", "tsushima_wako_cannon", "gyeongbok_jurchen_fire"]


func test_the_keg_and_the_shells_burn_with_the_powder_fire() -> void:
	assert_object(KEG.blast).is_not_null()
	assert_object(KEG.staves).is_not_null()
	assert_bool(KEG.staves.fire).is_false()  # 불덩이는 하나만 (StageBlastFx)
	for n: String in SHELLS:
		var d := load("res://data/stages/hazards/%s.tres" % n) as BattleEventData
		assert_object(d.blast).override_failure_message(n).is_not_null()
		assert_int(d.shape).is_equal(BattleEventData.Shape.CIRCLE)
		assert_float(d.blast.smoke_life).is_less(KEG.blast.smoke_life)  # 화약통이 이 전장의 주인공


func test_a_blast_is_two_draws_and_ends() -> void:
	var n := auto_free(StageBlastFx.make(KEG.blast)) as StageBlastFx
	add_child(n)
	assert_int(n.get_child_count()).is_equal(2)  # 연기, 그 위에 불
	n.set_process(false)
	n._process(KEG.blast.fire_life)
	assert_bool((n.get_child(1) as Node2D).visible).is_false()
	assert_bool((n.get_child(0) as Node2D).visible).is_true()  # 연기가 더 오래 남는다
	n._process(KEG.blast.smoke_life)
	assert_bool(n.is_queued_for_deletion()).is_true()


func test_the_current_fills_the_lane_and_drains() -> void:
	for i in 3:
		var d := load("res://data/stages/hazards/myeongnyang_current_%d.tres" % (i + 1)) as LaneStrikeData
		assert_object(d.current).is_not_null()
		var lane := auto_free(Node2D.new()) as Node2D
		add_child(lane)
		var r := d.rows[0]
		var n := LaneCurrentFx.play(lane, d.current, r, d.half_width)
		assert_object(n).is_not_null()
		assert_vector(n.position).is_equal(Vector2((r.y + r.z) * 0.5, r.x))
		assert_float(n._quad.size.x).is_equal_approx(r.z - r.y, 0.01)
		assert_float(n._quad.size.y).is_equal_approx((d.half_width + LaneCurrentFx.OUT) * 2.0, 0.01)
		assert_float(float((n.material as ShaderMaterial).get_shader_parameter("gone"))).is_equal(0.0)  # 친 순간엔 줄이 가득
		n.set_process(false)
		n._process(LaneCurrentFx.LIFE)
		assert_bool(n.is_queued_for_deletion()).is_true()
