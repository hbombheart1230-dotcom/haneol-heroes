extends GdUnitTestSuite
## 대장 기술이 맞는 순간 (30, BossHitFx): 자료가 걸린 기술은 그물·셰이더로만, 칸은 스스로 비고, 난수는 VfxRng만.

const SETS := ["oidang", "mukpo", "galdahap", "oshiwake", "garden_mid", "waegun_mid", "north_mid"]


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
		assert_int(n.layers().size()).is_between(1, 8)  # 겹 = 그리기 수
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
		"oshiwake": ["silla_relief_chief"], "garden_mid": ["cc_beetle_drummer", "cc2_frog", "cc2_mantis", "cc2_toad", "cc_mantis", "cc_hopper_captain", "gu_ink_rain_frog", "gu_painted_toad", "mk_frog", "mk_mantis_chief"],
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
	assert_int((host.get_child(0) as BossHitFx).layers().size()).is_equal(10)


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


## 봉우리: 미리 어두워진 자리에는 그늘을 또 깔지 않고, 가운데 심은 0.3초 안에 사라진다.
func test_peak_is_one_short_beat() -> void:
	var d := load("res://data/vfx/hit/floor_wood.tres") as BossHitData
	assert_float(d.peak).is_greater(0.0)
	var n := _node(d)
	n._braced = n._now
	n.hit(Vector2.ZERO, 100.0)
	assert_int(n._shade.live()).is_equal(0)
	assert_int(n._peak.live()).is_equal(1)
	assert_float(d.peak_time).is_less(0.3)
	for i in 14:
		n._process(1.0 / 60.0)
	assert_int(n._peak.live()).is_equal(0)
	assert_int(n._chips.live()).is_equal(1)
	n.hit(Vector2.ZERO, 100.0)
	assert_int(n._shade.live()).is_equal(1)


## 예고가 끊긴 적은 바닥을 어둡게 하지 않고 놓아 준다.
func test_brace_lets_go_when_the_windup_is_gone() -> void:
	var n := _node(load("res://data/vfx/hit/floor_wood.tres") as BossHitData)
	n._brace = {"who": weakref(auto_free(Node.new())), "serial": 1, "r": 100.0}
	n._process(1.0 / 60.0)
	assert_bool(n._brace.is_empty()).is_true()
	assert_int(n._shade.live()).is_equal(0)


## 그림이 닿는 끝 = 판정 끝 (가로·세로 90~105%): 온전한 원으로 맞는데 그림이 납작하거나 좁으면 빈 곳에서 맞는다 (12-25, 화살 59%였음).
## 셰이더 식의 상수를 글로 읽어 셈하므로 셰이더만 바뀌어도 잡힌다. 몸이 가리는 착지처럼 일부러 넘기는 것은 reach > 1로 드러낸다.
func test_picture_reaches_the_hit_edge() -> void:
	var shot := FileAccess.get_file_as_string("res://shaders/boss_hit_shot.gdshader")
	var jet := FileAccess.get_file_as_string("res://shaders/boss_hit_jet.gdshader")
	var chip := FileAccess.get_file_as_string("res://shaders/boss_hit_chip.gdshader")
	var press := FileAccess.get_file_as_string("res://shaders/boss_hit_press.gdshader")
	assert_str(shot).contains("float far = 0.95 * sqrt(COLOR.g);")
	assert_str(jet).contains("(0.45 + 0.52 * c.g) * reach")
	assert_str(chip).contains("0.55 + 0.5 * COLOR.g")
	for f in DirAccess.get_files_at("res://data/vfx/hit"):
		var d := load("res://data/vfx/hit/" + f.trim_suffix(".remap")) as BossHitData
		if d == null:
			continue
		var far := {}
		if d.shots > 0:
			far["살"] = 0.95
		if d.jets:
			far["줄기"] = 0.97 * d.reach
		if d.chips:
			far["조각"] = 1.05
		if d.crack > 0.0:
			far["금"] = d.crack
		if d.press:
			assert_str(press).contains("float full = 0.8 + 0.2 * rnd(id + 20.0);")
		if far.is_empty():
			continue
		var best := 0.0
		for k: String in far:
			best = maxf(best, far[k])
		assert_float(best).override_failure_message("%s 가로 %s" % [f, far]).is_between(0.9, maxf(1.05, 0.97 * d.reach + 0.001))
		assert_float(best * d.squash).override_failure_message("%s 세로 %s" % [f, far]).is_between(0.9, maxf(1.05, 0.97 * d.reach + 0.001))


## 세우는 기술: "꽂힌 점"이면 세운 쪽으로, "맞는 원"이면 맞는 자리 그대로. 세운 것이 원 밖에 서는 기술은 "맞는 원"이어야 한다 (안 보이는 것에 맞지 않게).
func test_planting_moves_draw_where_they_hit() -> void:
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load("res://data/enemies/waegun_soldier.tres") as EnemyData
	add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector2.ZERO
	e.attack.target_point = Vector2(300, 0)
	var a := EnemyAttackData.new()
	a.kind = EnemyAttackData.Kind.SLAM
	a.radius = 70.0
	a.spawn_on_strike = e.data
	a.spawn_toward_px = 90.0
	var h := BossHitData.new()
	assert_vector(BossHitFx.spot(e, a, h)).is_equal_approx(Vector2(210, 0), Vector2(0.1, 0.1))
	h.at = 1
	assert_vector(BossHitFx.spot(e, a, h)).is_equal_approx(Vector2(300, 0), Vector2(0.1, 0.1))
	for id: String in ["waegun_commander", "yodong_murongxi"]:  # spawn_toward_px를 쓰는 대장 모두
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		for p: EnemyAttackData in d.phases[0].patterns + ([d.attack] if d.attack else []):
			if p and p.spawn_on_strike and p.spawn_toward_px > p.radius:
				var hit := BossHitFx.found(d.attack_fx, BossElementFx.move_id(p)) as BossHitData
				assert_bool(hit == null or hit.at == 1).override_failure_message("%s %s" % [id, p.move_name]).is_true()
