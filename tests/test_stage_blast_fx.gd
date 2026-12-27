extends GdUnitTestSuite
## 전장 장치의 새 그림 (33): 화약 터짐(StageBlastFx)·솟는 불길(StageFlareFx)과 울돌목 물살(LaneCurrentFx)이 판정 넓이만큼, 정해진 그리기 수로 뜨고 스스로 없어진다.

const KEG := preload("res://data/stages/hazards/tsushima_keg.tres")
const SHELLS := ["noryang_fire_arrows", "tsushima_wako_cannon", "gyeongbok_jurchen_fire"]


func test_the_keg_blasts_and_the_shots_flare_up() -> void:
	assert_object(KEG.blast).is_not_null()
	assert_object(KEG.staves).is_not_null()
	assert_bool(KEG.staves.fire).is_false()  # 불덩이는 하나만 (StageBlastFx)
	for n: String in SHELLS:
		var d := load("res://data/stages/hazards/%s.tres" % n) as BattleEventData
		assert_object(d.flare).override_failure_message(n).is_not_null()
		assert_int(d.shape).is_equal(BattleEventData.Shape.CIRCLE)
		assert_float(d.flare.life()).is_less(KEG.blast.smoke_life)  # 화약통이 이 전장의 주인공


## 솟는 불길: 치는 틀에 이미 서 있고, 위로만 뻗고, 저마다 다른 때에 다 꺼진다.
func test_a_flare_stands_up_and_burns_out() -> void:
	for path: String in ["arrow_flare", "shell_flare", "shell_flare_deck", "shell_flare_row"]:
		var look := load("res://data/vfx/stage/%s.tres" % path) as StageFlareData
		var n := auto_free(StageFlareFx.make(look, 80.0)) as StageFlareFx
		add_child(n)
		n.set_process(false)
		var up := 0
		for f: Array in n._all:
			var bone := StageFlareFx.spine(f, 0.12)
			if not bone.is_empty():
				up += 1
				assert_float((bone[0] as PackedVector2Array)[-1].y).is_less(f[0].y)
			assert_array(StageFlareFx.spine(f, look.life())).is_empty()
		assert_int(up).is_greater(4)
		n._process(look.life())
		assert_bool(n.is_queued_for_deletion()).is_true()


func test_fire_and_smoke_are_two_layers_and_end() -> void:
	var n := auto_free(StageBlastFx.make(KEG.blast)) as StageBlastFx
	add_child(n)
	assert_int(n.get_child_count()).is_equal(2)  # 불, 그 위에 가운데를 메우는 연기
	n.set_process(false)
	n._process(KEG.blast.fire_life)
	assert_bool((n.get_child(0) as Node2D).visible).is_false()
	assert_bool((n.get_child(1) as Node2D).visible).is_true()  # 연기가 더 오래 남는다
	n._process(KEG.blast.smoke_life)
	assert_bool(n.is_queued_for_deletion()).is_true()


## 시뮬(GameTime.clock)에서는 물길과 떨어지는 것의 그림 노드가 안 생기고, 진짜 판에서는 생긴다.
func test_no_picture_is_made_in_a_simulation() -> void:
	var lane := auto_free(Node2D.new()) as Node2D
	add_child(lane)
	var cur := load("res://data/stages/hazards/myeongnyang_current_1.tres") as LaneStrikeData
	var ev := auto_free(BattleEvent.new(load("res://data/stages/hazards/yodong_rockfall.tres") as BattleEventData)) as BattleEvent
	var was := GameTime.clock
	for sim: bool in [true, false]:
		GameTime.clock = (func() -> int: return 1000) if sim else Callable()
		var water := LaneCurrentFx.play(lane, cur.current, Vector3(0, -300, 300), cur.half_width)
		var rock := EventDropFx.make(ev)
		GameTime.clock = was
		assert_bool(water == null).is_equal(sim)
		assert_bool(rock == null).is_equal(sim)
		if rock:
			auto_free(rock)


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
		assert_float(float((n.material as ShaderMaterial).get_shader_parameter("tail"))).is_less(-r.z)  # 친 순간엔 줄이 가득
		n.come(LaneCurrentFx.RUN)
		assert_float(float((n.material as ShaderMaterial).get_shader_parameter("head"))).is_less(-r.z * 0.4)  # 물마루는 뒤쪽 끝에서 온다
		n.release()
		assert_float(float((n.material as ShaderMaterial).get_shader_parameter("head"))).is_greater((r.z - r.y) * 0.5)
		n.set_process(false)
		n._process(LaneCurrentFx.FULL + 0.05)
		var tail := float((n.material as ShaderMaterial).get_shader_parameter("tail"))
		n._process(0.2)
		assert_float(float((n.material as ShaderMaterial).get_shader_parameter("tail"))).is_greater(tail + 100.0)  # 꼬리가 흐르는 쪽으로 빠져나간다
		assert_float(LaneCurrentFx.LIFE).is_less_equal(0.6)  # 판정이 끝난 물이 벽처럼 남지 않는다
		n._process(LaneCurrentFx.LIFE)
		assert_bool(n.is_queued_for_deletion()).is_true()


## 한 줄 다섯 발은 불길 마디 하나·조각 마디 하나로 그린다: 자리마다 가닥 수는 그대로.
func test_a_row_of_shells_is_drawn_together() -> void:
	var look := load("res://data/vfx/stage/shell_flare_row.tres") as StageFlareData
	var spots := PackedVector2Array([Vector2.ZERO, Vector2(150, 0), Vector2(300, 0)])
	var one := auto_free(StageFlareFx.make(look, 80.0)) as StageFlareFx
	var row := auto_free(StageFlareFx.make(look, 80.0, spots)) as StageFlareFx
	assert_int(row._all.size()).is_equal(one._all.size() * 3)
	var bits := auto_free(FlowShards.make(look.bits, Vector2.UP, 80.0, spots)) as FlowShards
	assert_int(bits._bits.size()).is_equal((look.bits.shards + look.bits.sparks) * 3)
	for s in spots:
		assert_int(row._all.filter(func(f: Array) -> bool: return f[9] == s).size()).is_equal(one._all.size())
		for b in bits._bits.filter(func(x: Dictionary) -> bool: return x["from"] == s):
			var at := FlowShards.at(b, look.bits, look.bits.shard_life)
			assert_float(Vector2(at.x, at.y).distance_to(s)).is_less_equal(80.0 * look.bits.reach.y)
