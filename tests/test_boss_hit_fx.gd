extends GdUnitTestSuite
## 대장 기술이 맞는 순간 (30, BossHitFx): 자료가 걸린 기술은 그물·셰이더로만, 칸은 스스로 비고, 난수는 VfxRng만.

const SETS := ["oidang", "mukpo", "galdahap", "oshiwake", "waki", "garden_mid", "galohan", "tsushima"]


func _fx(id: String) -> EnemyFxSet:
	return load("res://data/vfx/enemy/%s_fx.tres" % id) as EnemyFxSet


func _hits() -> Array[BossHitData]:
	var out: Array[BossHitData] = []
	for id: String in SETS:
		for v: Variant in _fx(id).hits.values():
			if v is BossHitData:
				out.append(v)
	return out


func _node(d: BossHitData) -> BossHitFx:
	var n: BossHitFx = auto_free(BossHitFx.make(d))
	n.set_process(false)
	add_child(n)
	n.set_process(false)
	return n


func test_every_set_has_hits_with_a_palette() -> void:
	for id: String in SETS:
		assert_int(_fx(id).hits.size()).is_greater(0)
	for d in _hits():
		assert_object(d.palette).is_not_null()
		assert_float(d.life).is_less_equal(GwStormLayer.WRAP - 0.5)


func test_layers_fill_once_and_empty_themselves() -> void:
	for d in _hits():
		var n := _node(d)
		n.hit(Vector2.ZERO, 120.0, 40.0)
		assert_int(n.layers().size()).is_between(1, 6)  # 겹 = 그리기 수
		for l in n.layers():
			assert_int(l.live()).is_greater(0)
		for i in 60 * 3:
			n._process(1.0 / 60.0)
		for l in n.layers():
			assert_int(l.live()).is_equal(0)
			assert_bool(l.visible).is_false()


## 표시 여덟이 한꺼번에 터져도 겹(그리기) 수는 그대로다.
func test_eight_marks_share_the_same_layers() -> void:
	var d := load("res://data/vfx/hit/galdahap_mark.tres") as BossHitData
	var n := _node(d)
	n.hit(Vector2.ZERO, 70.0)
	var one := n.layers().size()
	for i in 7:
		n.hit(Vector2(i * 50, 0), 70.0)
	assert_int(n.layers().size()).is_equal(one)
	assert_int(n.layers()[0].live()).is_equal(8)


func test_replaced_picture_is_found_by_resource() -> void:
	var fx := _fx("galdahap")
	var v := load("res://data/vfx/enemy/galdahap_mark_snow.tres") as SkillVfxData
	assert_object(BossHitFx.found(fx, v)).is_not_null()
	assert_bool(BossHitFx.instead(fx, v, Vector2.ZERO, 70.0)).is_true()
	assert_bool(BossHitFx.instead(fx, null, Vector2.ZERO, 70.0)).is_false()
	assert_object(BossHitFx.found(null, "x")).is_null()


## 물결은 시차대로 태어나고 도넛 안쪽 끝에서 시작한다.
func test_waves_start_at_the_safe_edge() -> void:
	var d := load("res://data/vfx/hit/oshiwake_ripple.tres") as BossHitData
	var n := _node(d)
	n.hit(Vector2.ZERO, 500.0, 200.0)
	assert_int(n._waves.live()).is_equal(d.waves)
	assert_float(n._waves.data[0].b).is_equal_approx(0.4, 0.001)
	assert_float(n._waves.data[1].r - n._waves.data[0].r).is_equal_approx(d.wave_gap, 0.001)


func test_warmup_collects_hits() -> void:
	assert_int(FxWarmup.collect([_fx("oidang")])["flow"].count(BossHitFx.JET)).is_equal(1)
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	BossHitFx.warm(host)
	assert_int((host.get_child(0) as BossHitFx).layers().size()).is_equal(6)


func test_no_global_random() -> void:
	seed(5)
	var want := randi()
	seed(5)
	_node(load("res://data/vfx/hit/waki_flag.tres") as BossHitData).hit(Vector2.ZERO, 180.0)
	assert_int(randi()).is_equal(want)


## 바닥 종류마다 중갑 졸병의 무거운 내려찍기가 때린 순간이 있다 (물 바닥 말고).
func test_heavy_slam_has_a_floor() -> void:
	for id: StringName in [&"wood", &"earth", &"ice", &"paper"]:
		var h := GroundHitData.get_default().kind(id).heavy
		assert_object(h).is_not_null()
		assert_int(_node(h).layers().size()).is_between(2, 6)


## 돌진 길 (갈로한 말발굽): 발이 번갈아 디디며 차례로, 띠 안에서만. 길 하나와 양옆 띠 둘이 함께여도 칸이 모자라지 않는다.
func test_a_run_steps_along_the_lane_in_turn() -> void:
	var d := load("res://data/vfx/hit/galohan_hoof.tres") as BossHitData
	for long: float in [300.0, 560.0]:
		var s := BossHitFx.steps(d, Vector2.ZERO, Vector2(long, 0), 100.0)
		assert_int(s.size()).is_between(3, 8)
		assert_int(s.size() * 3).is_less_equal(BossHitFx.CAP)
		for i in s.size():
			assert_float(s[i].x).is_between(0.0, long)
			assert_float(absf(s[i].y)).is_less(50.0)  # 발 디딘 가운데가 띠 안
			assert_float(s[i].z).is_between(0.0, d.run_time)
			if i > 0:
				assert_float(s[i].x).is_greater(s[i - 1].x)
				assert_float(s[i].z).is_greater(s[i - 1].z)
				assert_float(s[i].y * s[i - 1].y).is_less(0.0)


## 먼지도 겹 하나: 몇 자리가 터져도 노드 하나, 다 옅어지면 숨는다.
func test_dust_is_one_layer_and_clears() -> void:
	var d := load("res://data/vfx/hit/soda_land.tres") as BossHitData
	var n := _node(d)
	n.hit(Vector2.ZERO, 140.0)
	n.hit(Vector2(200, 0), 140.0)
	assert_bool(n._dust.visible).is_true()
	assert_int(n._puffs.size()).is_equal(2)
	for i in 90:
		n._process(1.0 / 60.0)
	assert_bool(n._dust.visible).is_false()
	assert_int(n._puffs.size()).is_equal(0)
