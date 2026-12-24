extends GdUnitTestSuite
## 대장 기술이 맞는 순간 (30, BossHitFx): 자료가 걸린 기술은 그물·셰이더로만, 칸은 스스로 비고, 난수는 VfxRng만.

const SETS := ["oidang", "mukpo", "oshiwake", "garden_mid", "waegun_mid", "north_mid", "galohan", "tsushima"]


func _fx(id: String) -> EnemyFxSet:
	return load("res://data/vfx/enemy/%s_fx.tres" % id) as EnemyFxSet


func _hits() -> Array[BossHitData]:
	var out: Array[BossHitData] = []
	for id: String in SETS:
		for v: Variant in _fx(id).hits.values():
			if v is BossHitData and not (v as BossHitData).surge:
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
		assert_int(n.layers().size()).is_between(1, 7)  # 겹 = 그리기 수
		for l in n.layers():
			assert_int(l.live()).is_greater(0)
		for i in 60 * 3:
			n._process(1.0 / 60.0)
		for l in n.layers():
			assert_int(l.live()).is_equal(0)
			assert_bool(l.visible).is_false()


## 표시 여덟이 한꺼번에 터져도 겹(그리기) 수는 그대로다.
func test_eight_marks_share_the_same_layers() -> void:
	var d := load("res://data/vfx/hit/floor_wood.tres") as BossHitData
	var n := _node(d)
	n.hit(Vector2.ZERO, 70.0)
	var one := n.layers().size()
	for i in 7:
		n.hit(Vector2(i * 50, 0), 70.0)
	assert_int(n.layers().size()).is_equal(one)
	assert_int(n.layers()[0].live()).is_equal(8)


func test_replaced_picture_is_found_by_resource() -> void:
	var fx := _fx("oidang")
	var v := load("res://data/vfx/enemy/oidang_land_mud.tres") as SkillVfxData
	assert_object(BossHitFx.found(fx, v)).is_not_null()
	assert_bool(BossHitFx.instead(fx, null, Vector2.ZERO, 70.0)).is_false()
	assert_object(BossHitFx.found(null, "x")).is_null()


## 걸린 이름과 그림이 그 적의 자료에 정말 있다 (이름을 바꾸면 조용히 옛 그림으로 돌아가지 않게).
func test_keys_are_real_moves() -> void:
	const OWNERS := {"oidang": ["cc_frog"], "mukpo": ["mukpodo_squirrel", "draw/mukpo_pool"],
		"oshiwake": ["silla_relief_chief"], "garden_mid": ["cc_beetle_drummer", "cc_hopper_captain", "cc2_toad"],
		"waegun_mid": ["waegun_gunner_captain", "tsushima_crossbow", "waegun_drummer"],
		"north_mid": ["khitan_bow_captain", "jurchen_bow_captain", "yodong_archer", "jurchen_elite", "fg_driver"]}
	for id: String in OWNERS:
		var text := ""
		for o: String in OWNERS[id]:
			text += FileAccess.get_file_as_string("res://data/enemies/%s.tres" % o)
		for key: Variant in _fx(id).hits:
			if key is String and (key as String).contains("@"):  # "기술 이름@적": 그 적의 자료에 (cone = 이름 없는 부채꼴)
				var own := FileAccess.get_file_as_string("res://data/enemies/%s.tres" % (key as String).get_slice("@", 1))
				var move := (key as String).get_slice("@", 0)
				assert_str(own).contains("kind = 3" if move == "cone" else "\"%s\"" % move)
				continue
			var want := (key as Resource).resource_path if key is Resource else "\"%s\"" % key
			assert_str(text).contains(want)


## 어두워진 몸의 자식이어도 색 칸(방향·높이)이 그대로 가고, 자리는 전장 좌표다.
func test_dimmed_moving_body_does_not_bend_the_shapes() -> void:
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load("res://data/enemies/waegun_soldier.tres") as EnemyData
	add_child(e)
	e.set_physics_process(false)
	e.position = Vector2(300, 80)
	e.modulate = Color(0.72, 0.72, 0.72, 1.0)
	var n := BossHitFx.make(load("res://data/vfx/hit/floor_wood.tres") as BossHitData)
	e.add_child(n)
	n.hit(Vector2(10, 20), 100.0)
	assert_vector(n.global_position).is_equal_approx(Vector2.ZERO, Vector2(0.01, 0.01))
	assert_float(n.modulate.r * e.modulate.r).is_equal_approx(1.0, 0.001)
	for i in 80:
		n._process(1.0 / 60.0)
	assert_bool(n.is_processing()).is_false()  # 다 비면 쉰다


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
	assert_int((host.get_child(0) as BossHitFx).layers().size()).is_equal(7)


func test_no_global_random() -> void:
	seed(5)
	var want := randi()
	seed(5)
	_node(load("res://data/vfx/hit/floor_wood.tres") as BossHitData).hit(Vector2.ZERO, 180.0)
	assert_int(randi()).is_equal(want)


## 바닥 종류마다 중갑 졸병의 무거운 내려찍기가 때린 순간이 있다 (물 바닥 말고).
func test_heavy_slam_has_a_floor() -> void:
	for id: StringName in [&"wood", &"earth", &"ice", &"paper"]:
		var h := GroundHitData.get_default().kind(id).heavy
		assert_object(h).is_not_null()
		assert_int(_node(h).layers().size()).is_between(2, 6)


## 돌진 길 (갈로한 말발굽): 달린 쪽으로 차례로, 한 번의 튐까지 띠 안에. 옆 띠(길이보다 넓음)도 가로지르지 않는다 (독립 검토 12-25).
func test_a_run_steps_along_the_lane_in_turn() -> void:
	var d := load("res://data/vfx/hit/galohan_hoof.tres") as BossHitData
	var most := 0
	for c: Vector2 in [Vector2(300, 100), Vector2(560, 110), Vector2(165, 320), Vector2(308, 320)]:
		var s := BossHitFx.steps(d, Vector2.ZERO, Vector2(c.x, 0), c.y)
		var r := BossHitFx.step_radius(d, c.y)
		most = maxi(most, s.size())
		for v in s:
			assert_float(v.x).is_between(r * 0.99, c.x - r * 0.99)
			assert_float(absf(v.y) + r).is_less_equal(c.y * 0.5 + 8.0)
			assert_float(v.z).is_equal_approx(d.run_time * v.x / c.x, 0.001)  # 늦음 = 달린 만큼
	assert_int(8 + 2 * most).is_less_equal(d.slots)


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


## 중장의 비: 양옆 표시도 한가운데와 같은 부품으로 터진다 (예전엔 양옆 원에 맞아도 아무 그림이 없었다).
func test_rain_marks_draw_the_same_hit() -> void:
	for row: Array in [["waegun_gunner_captain", "waegun_mid"], ["khitan_bow_captain", "north_mid"], ["yodong_archer", "north_mid"],
			["jurchen_bow_captain", "north_mid"], ["tsushima_crossbow", "waegun_mid"], ["cc_hopper_captain", "garden_mid"]]:
		var d := load("res://data/enemies/%s.tres" % row[0]) as EnemyData
		var rain := d.patterns.filter(func(a: EnemyAttackData) -> bool: return a.marks != null and a.marks.hit != null)
		assert_int(rain.size()).override_failure_message(row[0]).is_greater(0)
		for a: EnemyAttackData in rain:
			assert_int(a.marks.hit.shots).is_greater(0)
			assert_object(BossHitFx.found(_fx(row[1]), BossElementFx.move_id(a))).override_failure_message(row[0]).is_same(a.marks.hit)


## 띠를 따라 솟는 자리: 띠 안에만, 칸 수(CAP)보다 적게.
func test_band_spots_stay_inside() -> void:
	var spots := BossHitFx.along(Vector2(10, 20), Vector2.RIGHT, 1500.0, 110.0)
	assert_int(spots.size()).is_between(5, BossHitFx.CAP - 1)
	assert_float(spots[0].x).is_equal_approx(10.0 - 750.0 + 110.0 * BossHitFx.BAND_R, 0.1)
	assert_float(spots[-1].x).is_equal_approx(10.0 + 750.0 - 110.0 * BossHitFx.BAND_R, 0.1)
	assert_int(BossHitFx.along(Vector2.ZERO, Vector2.UP, 60.0, 110.0).size()).is_equal(1)
	var tide := (load("res://data/enemies/ny_flagship_captain.tres") as EnemyData).patterns[0].marks
	assert_object(tide.hit).is_not_null()
	assert_bool(BossHitFx.marked(tide, Vector2.ZERO, Vector2.RIGHT, 0.0)).is_true()
	assert_bool(BossHitFx.marked(BossMarkData.new(), Vector2.ZERO, Vector2.RIGHT, 100.0)).is_false()


## 물마루: 물은 띠 안에만, 친 적 쪽에서 들어와 스스로 없어진다.
func test_tide_comes_from_the_striker_and_leaves() -> void:
	var d := load("res://data/vfx/hit/tide.tres") as BossHitData
	assert_bool(d.surge).is_true()
	var n := TideBandFx.make(d, 1500.0, 110.0)
	add_child(n)
	assert_vector(n.polygon[2]).is_equal(Vector2(750, 55))
	for i in 60:
		n._process(1.0 / 60.0)
	assert_bool(n.is_queued_for_deletion()).is_true()


## 새 셰이더 둘도 판 시작에 데운다 (첫 물마루·첫 먹비에 멈칫하지 않게).
func test_tide_and_ink_rain_are_warmed() -> void:
	assert_array(FxWarmup.collect([load("res://data/enemies/ny_flagship_captain.tres")])["flow"]).contains([TideBandFx.SHADER])
	assert_array(FxWarmup.collect([load("res://data/enemies/mk_frog.tres")])["flow"]).contains([RainCurtain.RAIN])


## 어려움부터 뽑기로 나오는 비도 같은 부품: 표시에 걸려 있으면 한가운데도 그것으로 (군대 벌에 이름이 없어도).
func test_drawn_rains_use_the_new_hit() -> void:
	for p: String in ["gwanggaeto_mid/arrow_rain", "gwanggaeto_mid/gong_arrow_rain", "gwanggaeto_mid/horn_arrow_rain", "gyeongbok_mid/horn_rain",
			"manchuria/arrow_rain", "sejong_saimdang_mid/fg_rain", "sejong_saimdang_mid/ts_bolt_rain", "sejong_saimdang_mid/c2_spear_rain",
			"sejong_saimdang_mid/mk_ink_rain", "sejong_saimdang_mid/c2_toad_rain"]:
		var a := load("res://data/enemies/draw/%s.tres" % p) as EnemyAttackData
		assert_object(a.marks.hit).override_failure_message(p).is_not_null()
		assert_int(a.kind).override_failure_message(p).is_equal(EnemyAttackData.Kind.SLAM)
