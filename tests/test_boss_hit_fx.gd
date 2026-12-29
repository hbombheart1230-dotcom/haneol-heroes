extends GdUnitTestSuite
## 대장 기술이 맞는 순간 (30, BossHitFx): 자료가 걸린 기술은 그물·셰이더로만, 칸은 스스로 비고, 난수는 VfxRng만.

const SETS := ["oidang", "mukpo", "galdahap", "garden_mid", "waegun_mid", "north_mid", "murongxi", "galohan", "tsushima"]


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
		assert_int(n.layers().size() + (1 if d.split else 0)).is_between(1, 8)  # 겹 = 그리기 수 (가른 땅 AxeSplitFx = 한 번)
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
	assert_bool(BossHitFx.instead(fx, null, Vector2.ZERO, 70.0)).is_false()
	assert_object(BossHitFx.found(null, "x")).is_null()


## 걸린 이름과 그림이 그 적의 자료에 정말 있다 (이름을 바꾸면 조용히 옛 그림으로 돌아가지 않게).
func test_keys_are_real_moves() -> void:
	const OWNERS := {"oidang": ["cc_frog"], "mukpo": ["mukpodo_squirrel", "draw/mukpo_pool"], "galdahap": ["jurchen_chieftain"],
		"garden_mid": ["cc_beetle_drummer", "cc2_frog", "cc2_mantis", "cc2_toad", "cc_mantis", "cc_hopper_captain", "gu_ink_rain_frog", "gu_painted_toad", "mk_frog", "mk_mantis_chief", "draw/sejong_saimdang_mid/c2_spit"],
		"waegun_mid": ["waegun_gunner_captain", "tsushima_crossbow", "waegun_drummer", "draw/gwanggaeto_mid/ford_mud", "draw/sejong_saimdang_mid/ts_sand_field"],
		"north_mid": ["khitan_bow_captain", "jurchen_bow_captain", "yodong_archer", "jurchen_elite", "fg_driver"]}
	for id: String in OWNERS:
		var text := ""
		for o: String in OWNERS[id]:
			text += FileAccess.get_file_as_string("res://data/enemies/%s.tres" % o)
		for key: Variant in _fx(id).hits:
			if key is String and (key as String).contains("@"):  # "기술 이름@적": 그 적의 자료에 (cone = 이름 없는 부채꼴)
				var own := FileAccess.get_file_as_string("res://data/enemies/%s.tres" % (key as String).get_slice("@", 1))
				var pool := "res://data/enemies/draw/%s_pool.tres" % (key as String).get_slice("@", 1)
				for dep in (ResourceLoader.get_dependencies(pool) if ResourceLoader.exists(pool) else PackedStringArray()):  # 뽑기로 나오는 기술 (다라치 35)
					own += FileAccess.get_file_as_string(dep.get_slice("::", dep.get_slice_count("::") - 1))
				var move := (key as String).get_slice("@", 0)
				assert_str(own).contains("kind = 3" if move == "cone" else "\"%s\"" % move)
				continue
			var want := (key as Resource).resource_path if key is Resource else "\"%s\"" % String(key).trim_suffix("+")  # "+" = 획과 같이 튀는 것
			if key is String and (key as String).begins_with("cone@"):  # 그 적의 베기 (30 중장)
				want = "&\"%s\"" % (key as String).trim_prefix("cone@")
			assert_str(text).contains(want)


## 어두워진 몸의 자식이어도 색 칸(방향·높이)이 그대로 가고, 자리는 전장 좌표다.
func test_dimmed_moving_body_does_not_bend_the_shapes() -> void:
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load("res://data/enemies/waegun_soldier.tres") as EnemyData
	add_child(e)
	e.set_physics_process(false)
	e.position = Vector2(300, 80)
	e.modulate = Color(0.72, 0.72, 0.72, 1.0)
	var n := BossHitFx.make(load("res://data/vfx/hit/waki_flag.tres") as BossHitData)
	e.add_child(n)
	n.hit(Vector2(10, 20), 100.0)
	assert_vector(n.global_position).is_equal_approx(Vector2.ZERO, Vector2(0.01, 0.01))
	assert_float(n.modulate.r * e.modulate.r).is_equal_approx(1.0, 0.001)
	for i in 80:
		n._process(1.0 / 60.0)
	assert_bool(n.is_processing()).is_false()  # 다 비면 쉰다


## 물결은 시차대로 태어나고 도넛 안쪽 끝에서 시작한다.
func test_waves_start_at_the_safe_edge() -> void:
	var d := BossHitData.new()
	d.palette = load("res://data/vfx/flow/oshiwake_palette.tres") as FlowPaletteData
	d.waves = 2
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
	var warmed := {}
	for c in host.find_children("*", "BossHitFx", true, false):
		for l in (c as BossHitFx).layers():
			warmed[l.multimesh.mesh] = true
	for m: Mesh in [BossHitMesh.chips(), BossHitMesh.chips(true), BossHitMesh.jets(), BossHitMesh.crown(), BossHitMesh.wave(), BossHitMesh.shots(), BossHitMesh.disc(),
			GwStormMesh.of(&"crack"), GwStormMesh.of(&"big_crack"), GwStormMesh.of(&"glow")]:
		assert_bool(warmed.has(m)).is_true()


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
		assert_int(_node(h).layers().size()).is_between(2, 8)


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


## 물마루: 물은 띠를 끝까지 채우고, 친 적 쪽에서 들어와 스스로 없어진다.
func test_tide_comes_from_the_striker_and_leaves() -> void:
	var d := load("res://data/vfx/hit/tide.tres") as BossHitData
	assert_bool(d.surge).is_true()
	var n := TideBandFx.make(d, 1500.0, 110.0)
	add_child(n)
	assert_vector(n.polygon[0]).is_equal(Vector2(-750, -55))
	assert_float(n.polygon[2].y).is_between(55.0 + 110.0 * 0.1, 55.0 + 110.0 * 0.15)  # 나가는 쪽만 물결의 여유 (물마루 가운데 줄은 판정 끝)
	for i in 60:
		n._process(1.0 / 60.0)
	assert_bool(n.is_queued_for_deletion()).is_true()


## 중장 여덟의 베기: 무기마다 자료가 따로 있고, 휨·깊이·굵기·끝·때·조각 가운데 셋 넘게 서로 다르다 (색만 다른 같은 획 막기).
func test_mid_blades_differ_by_shape() -> void:
	var all: Array[BladeCutData] = []
	for id: String in ["waegun_mid", "north_mid", "garden_mid"]:
		var h := _fx(id).hits
		for k: Variant in h:
			if k is String and (k as String).begins_with("cone@"):
				assert_bool(ResourceLoader.exists("res://data/enemies/%s.tres" % (k as String).trim_prefix("cone@"))).is_true()
				all.append(h[k])
	assert_int(all.size()).is_equal(8)
	for i in all.size():
		assert_object(all[i].palette).is_not_null()
		for j in i:
			var n := 0
			for f: String in ["draw", "dry", "depth", "edge_px", "cover", "blunt", "spiral", "straight", "lines", "leaves", "leaf_px", "leaf_fat", "leaf_out"]:
				n += 1 if absf(float(all[i].get(f)) - float(all[j].get(f))) > 0.001 else 0
			assert_int(n).override_failure_message("%s ~ %s" % [all[i].resource_path, all[j].resource_path]).is_greater_equal(3)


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


## 젖은 진흙 조각은 돌과 다른 그물 (둥근 테)이고, 기본은 돌이다.
func test_soft_chips_use_their_own_mesh() -> void:
	assert_float(BossHitData.new().chip_soft).is_equal(0.0)
	assert_object(BossHitMesh.chips(true)).is_not_same(BossHitMesh.chips())
	assert_object(BossHitMesh.chips(true)).is_same(BossHitMesh.chips(true))
	assert_object(_node(load("res://data/vfx/hit/oidang_land.tres") as BossHitData)._chips.multimesh.mesh).is_same(BossHitMesh.chips(true))


## 봉우리: 맞는 틀에 심 하나, 0.3초 안에 사라지고 조각만 남는다.
func test_peak_is_one_short_beat() -> void:
	var d := load("res://data/vfx/hit/floor_wood.tres") as BossHitData
	assert_float(d.peak).is_greater(0.0)
	assert_float(d.peak_time).is_less(0.3)
	var n := _node(d)
	n.hit(Vector2.ZERO, 100.0)
	assert_int(n._shade.live()).is_equal(1)
	assert_int(n._peak.live()).is_equal(1)
	for i in 14:
		n._process(1.0 / 60.0)
	assert_int(n._peak.live()).is_equal(0)
	assert_int(n._chips.live()).is_equal(1)


func _striker(left: float, late: float = 0.0) -> Enemy:
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load("res://data/enemies/waegun_soldier.tres") as EnemyData
	add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector2.ZERO
	var a := EnemyAttackData.new()
	a.kind = EnemyAttackData.Kind.SLAM
	a.radius = 70.0
	e.attack.data = a
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack.target_point = Vector2(300, 0)
	e.attack.windup_serial = 5
	e.attack.late_hold = late
	e.attack._holding = false
	e.attack._chain_hit = false
	e.attack._timer = left
	return e


## 미리 어두워짐은 실제로 치기 0.05초 전에 한 번: 늦게 치기의 한 박자까지 센다. 친 순간에는 그늘을 또 깔지 않는다.
func test_ground_darkens_once_just_before_the_strike() -> void:
	var n := _node(load("res://data/vfx/hit/floor_wood.tres") as BossHitData)
	var e := _striker(0.03, 0.3)
	n.expect(e, 70.0)
	n._process(0.001)
	assert_int(n._shade.live()).is_equal(0)  # 고리는 다 찼지만 한 박자 남았다
	e.attack._holding = true
	e.attack._timer = 0.04
	n._process(0.001)
	n._process(0.001)
	assert_int(n._shade.live()).is_equal(1)
	e.attack.state = EnemyAttack.State.RECOVER
	n.hit(Vector2.ZERO, 70.0, 0.0, 0.0, e)
	assert_int(n._shade.live()).is_equal(1)
	assert_bool(n._braces.is_empty()).is_true()


## 예고가 끊기거나 새 예고로 바뀌거나 적이 없어지면 놓아 준다.
func test_brace_lets_go_when_the_windup_is_gone() -> void:
	var n := _node(load("res://data/vfx/hit/floor_wood.tres") as BossHitData)
	var e := _striker(0.5)
	n.expect(e, 70.0)
	e.attack.state = EnemyAttack.State.READY
	n._process(0.001)
	assert_bool(n._braces.is_empty()).is_true()
	e.attack.state = EnemyAttack.State.WINDUP
	n.expect(e, 70.0)
	e.attack.windup_serial += 1
	n._process(0.001)
	assert_bool(n._braces.is_empty()).is_true()
	n._braces[1] = {"who": weakref(auto_free(Node.new())), "serial": 1, "r": 70.0, "dark": false}
	n._process(0.001)
	assert_bool(n._braces.is_empty()).is_true()
	assert_int(n._shade.live()).is_equal(0)


## 노드 하나를 함께 쓰는 두 적: 저마다 제 자리를 어둡게 하고, 남이 깐 그늘 때문에 제 그늘이 빠지지 않는다.
func test_two_enemies_do_not_mix_their_shades() -> void:
	var n := _node(load("res://data/vfx/hit/floor_wood.tres") as BossHitData)
	var a := _striker(0.03)
	var b := _striker(0.4)
	n.expect(a, 70.0)
	n.expect(b, 70.0)
	n._process(0.001)
	assert_int(n._shade.live()).is_equal(1)
	n.hit(Vector2(500, 0), 70.0, 0.0, 0.0, b)  # b는 어둡게 못 하고 쳤다
	assert_int(n._shade.live()).is_equal(2)
	n.hit(Vector2.ZERO, 70.0, 0.0, 0.0, a)
	assert_int(n._shade.live()).is_equal(2)


## 떨어지는 자리의 끝 = 판정 끝 (가로·세로 90~105%): 그림이 좁거나 납작하면 빈 곳에서 맞는다 (12-25, 화살이 넓이의 59%였음).
## 일부러 넘기는 것만 이름과 한도를 적는다 (묵포공·오이당 착지: 큰 몸이 원을 거의 덮어, 튀는 줄기만 몸 밖으로 — 막은 원 안). 겹마다 따로 잰다. 봉우리의 뾰족한 끝과 솟은 막의 윗부분은 재지 않는다 (화면으로 본다).
const OVER := {"rain_spear": 1.1, "rain_spear_leaf": 1.1, "galdahap_mark": 1.45, "galdahap_ring": 1.2, "mukpo_land": 1.31, "oidang_land": 1.42, "oidang_stomp": 1.07, "shove_wood": 1.07, "waki_flag": 1.15}


func test_picture_reaches_the_hit_edge() -> void:
	assert_str(FileAccess.get_file_as_string("res://shaders/boss_hit_shot.gdshader")).contains("float far = 0.95 * sqrt(COLOR.g);")
	assert_str(FileAccess.get_file_as_string("res://shaders/boss_hit_jet.gdshader")).contains("(0.45 + 0.52 * c.g) * reach")
	assert_str(FileAccess.get_file_as_string("res://shaders/boss_hit_chip.gdshader")).contains("0.55 + 0.5 * COLOR.g")
	assert_str(FileAccess.get_file_as_string("res://shaders/boss_hit_crown.gdshader")).contains("mix(from, crown_to * reach, go)")
	assert_str(FileAccess.get_file_as_string("res://shaders/boss_hit_press.gdshader")).contains("float full = 0.8 + 0.2 * rnd(id + 20.0);")
	var seen := 0
	for f in DirAccess.get_files_at("res://data/vfx/hit"):
		var id := f.trim_suffix(".remap").trim_suffix(".tres")
		var d := load("res://data/vfx/hit/%s.tres" % id) as BossHitData
		if d == null or d.surge or id.begins_with("tip_"):  # 창끝 튐은 맞는 자리를 그리지 않는다 (판정 없음, test_tip_scatter)
			continue
		var far := {}
		if d.shots > 0:
			far["살"] = 0.95
		if d.jets:
			far["줄기"] = 0.97 * d.reach
		if d.chips:
			far["조각"] = 1.05 if d.chip_reach >= 1.0 else 1.05 * d.chip_reach + d.chip_size * d.chip_long * 0.971  # 긴 잎은 떨어진 뾰족한 끝까지 (0.62 × 1.45 × 1.08)
		for k: String in far:
			seen += 1
			assert_float(far[k]).override_failure_message("%s %s %.2f" % [id, k, far[k]]).is_between(0.9, float(OVER.get(id, 1.05)) + 0.001)
		if d.crown:  # 막은 밑에서 더 바깥으로 기운다: 밑이 넘치지만 않으면 된다
			assert_float(d.crown_to * d.reach).override_failure_message("%s 막" % id).is_less_equal(float(OVER.get(id, 1.05)) + 0.001)
		assert_float(d.crack).override_failure_message("%s 금" % id).is_less_equal(1.05)
		assert_float(d.squash).override_failure_message("%s 눌림" % id).is_equal(1.0)
	assert_int(seen).is_greater(20)


## 세우는 기술: "꽂힌 점"이면 실제로 세우는 밑자리(EnemyActions.plant_base), "맞는 원"이면 맞는 자리 그대로.
func test_planting_moves_draw_where_they_hit() -> void:
	var e := _striker(0.5)
	var a := e.attack.data
	a.spawn_on_strike = e.data
	a.spawn_toward_px = 90.0
	var h := BossHitData.new()
	assert_vector(BossHitFx.spot(e, a, h)).is_equal_approx(Vector2(210, 0), Vector2(0.1, 0.1))
	e.attack.target_point = Vector2(e.data.body_radius * 2.0 + 10.0, 0)  # 가까우면 우두머리 발밑까지는 안 간다
	assert_vector(BossHitFx.spot(e, a, h)).is_equal_approx(Vector2(e.data.body_radius * 2.0, 0), Vector2(0.1, 0.1))
	h.at = 1
	assert_vector(BossHitFx.spot(e, a, h)).is_equal_approx(e.attack.target_point, Vector2(0.1, 0.1))


## 세운 것이 맞는 원 밖에 서는 기술에 부품을 걸려면 "맞는 원"이어야 한다 (안 보이는 것에 맞지 않게). 그런 기술이 있는지도 함께 센다.
func test_far_planting_moves_must_draw_on_the_hit() -> void:
	var seen := {}
	for id: String in ["waegun_commander", "yodong_murongxi"]:  # spawn_toward_px를 쓰는 대장 모두
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		for ph in d.phases:
			for p: EnemyAttackData in ph.patterns:
				if p and p.spawn_on_strike and p.spawn_toward_px > p.radius:
					seen[p] = true
					var hit := BossHitFx.found(d.attack_fx, BossElementFx.move_id(p)) as BossHitData
					assert_bool(hit == null or hit.at == 1).override_failure_message("%s %s" % [id, p.move_name]).is_true()
	assert_int(seen.size()).is_greater(0)
