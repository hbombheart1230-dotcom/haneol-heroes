extends GdUnitTestSuite
## 광개토 낙뢰 새 그림 (GwStorm, 27): 그물은 한 번만, 칸은 돌려 쓰고 비우며, 판정·피해·박자는 그림과 무관하다.

const GW := "res://data/heroes/gwanggaeto.tres"


func _skill() -> LightningSkill:
	return (load(GW) as HeroData).kit.charge as LightningSkill


func _storm() -> GwStorm:
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var s := GwStorm.of(host)
	s.set_process(false)  # 시간은 시험이 돌린다
	return s


func test_one_storm_per_fx_layer_and_meshes_are_shared() -> void:
	var s := _storm()
	assert_object(GwStorm.of(s.get_parent())).is_same(s)
	for kind: StringName in GwStormMesh.SETS:
		assert_object(GwStormMesh.of(kind)).is_same(GwStormMesh.of(kind))
		assert_int(GwStormMesh.of(kind).surface_get_array_len(0)).is_greater(0)


## 번개 갈래: 꼭대기에서 땅(0,0)까지, 끝점은 그대로이고 가운데만 꺾인다.
func test_jag_keeps_ends_and_bends_between() -> void:
	var a := Vector2(40, -900)
	var p := GwStormMesh.jag(a, Vector2.ZERO, 0.1, 5)
	assert_int(p.size()).is_equal(33)
	assert_vector(p[0]).is_equal(a)
	assert_vector(p[-1]).is_equal(Vector2.ZERO)
	var off := 0.0
	for v in p:
		off = maxf(off, v.distance_to(Geometry2D.get_closest_point_to_segment(v, a, Vector2.ZERO)))
	assert_float(off).is_between(20.0, 260.0)


## 뚜렷한 줄기는 셋에 하나, 나머지는 가늘게. 여운은 늘 가늘다.
func test_one_in_three_is_a_main_bolt() -> void:
	var s := _storm()
	var main := 0
	for i in 9:
		s.fall(Vector2(i, 0), GwStorm.FALL, false)
		main += int(s._bolts.data[i].a >= 1.0)
	assert_int(main).is_equal(3)
	s.fall(Vector2.ZERO, GwStorm.FALL, false, true)
	assert_float(s._bolts.data[9].a).is_less(1.0)


## 다 산 칸은 비워지고 겹이 꺼진다 (그리기 0). 짧은 시계가 돌아도 묵은 칸이 되살아나지 않는다.
func test_layers_empty_themselves() -> void:
	var s := _storm()
	s.fall(Vector2.ZERO, 0.0, true)
	s.land_big(Vector2.ZERO, 100.0)
	s.land(Vector2.ZERO, 60.0)
	s.arc(Vector2.ZERO, Vector2(50, 0))
	assert_int(s._big.live()).is_equal(1)
	assert_bool(s._stones.visible).is_true()
	for i in 60 * 5:
		s._process(1.0 / 60.0)
	for l: GwStormLayer in [s._glow, s._cracks, s._big_cracks, s._crawl, s._stones, s._bolts, s._arcs, s._big, s._sparks, s._shafts, s._burst]:
		assert_int(l.live()).is_equal(0)
		assert_bool(l.visible).is_false()


## 큰 기둥의 곁줄기 수·굵기는 자료에서: 셰이더에는 수 + 굵기/8로 싣는다.
func test_big_pillar_takes_strands_and_width_from_data() -> void:
	var s := _storm()
	s.fall(Vector2.ZERO, GwStorm.FALL, true, false, 5, 2.0)
	assert_float(s._big.data[0].a).is_equal_approx(5.25, 0.01)
	s.fall(Vector2.ZERO, GwStorm.FALL, true, false, 99, 1.0)
	assert_float(s._big.data[1].a).is_equal_approx(GwStormMesh.STRANDS + 0.125, 0.01)
	assert_int(_skill().big_strands).is_between(1, GwStormMesh.STRANDS)


## 한 기둥: 첫 기둥만 오래 서고, 뒤따르는 기둥은 다음 것이 꽂히기 전에 꺼진다 (12-26: 첫 기둥이 0.1초라 29보다 약했다).
func test_first_pillar_stands_and_the_rest_flash() -> void:
	var l := _skill()
	assert_float(l.pillar_stay(false)).is_between(0.25, 0.35)
	assert_float(l.pillar_stay(true)).is_less(l.pillar_gap)
	assert_float(l.pillar_stay(true)).is_less_equal(0.1)


## 칸보다 많이 놓으면 가장 오래된 칸을 다시 쓴다.
func test_slots_wrap() -> void:
	var s := _storm()
	var cap := s._bolts.multimesh.instance_count
	for i in cap + 5:
		s.fall(Vector2(i, 0), 0.0, false)
	assert_int(s._bolts.live()).is_equal(cap)


## 맞기까지 틈이 짧으면 앞부분을 건너뛰어, 맞는 순간에는 늘 땅에 닿아 있다.
func test_bolt_lands_on_the_hit() -> void:
	var s := _storm()
	s._now = 1.0
	s.fall(Vector2.ZERO, 0.0, false)
	assert_float(1.0 - s._bolts.data[0].r).is_equal_approx(GwStorm.FALL, 0.01)
	s.fall(Vector2.ZERO, 0.5, false)
	assert_float(s._bolts.data[1].r).is_equal_approx(1.0, 0.01)
	assert_str(GwStorm.BOLT.code).contains("fall = %s" % GwStorm.FALL)  # 셰이더와 같은 값


## 기술 자료에서 그림만 뺀 사본: 원본은 그대로, 한 번만 복사.
func test_quiet_copy_leaves_the_original() -> void:
	var v := _skill().vfx_impact
	var q := GwStorm.quiet(v)
	assert_object(GwStorm.quiet(v)).is_same(q)
	assert_bool(q.has_decal()).is_false()
	assert_bool(q.has_bolt()).is_false()
	assert_int(q.count).is_equal(0)
	assert_bool(v.has_decal()).is_true()


## 그림을 바꿔도 판정 값은 27 전 그대로.
func test_skill_numbers_untouched() -> void:
	var s := _skill()
	assert_int(s.damage).is_equal(40)
	assert_float(s.splash_radius).is_equal_approx(80.0, 0.001)
	assert_int(s.max_bolts).is_equal(16)
	assert_float(s.bolt_beat).is_equal_approx(0.065, 0.0001)
	assert_float(s.last_radius_mult).is_equal_approx(1.5, 0.001)
	assert_float(s.last_gap).is_equal_approx(0.1, 0.0001)
	assert_int(s.linger_pulses).is_equal(3)


## 그림 난수는 VfxRng만 (전역 난수를 건드리면 같은 씨앗 판이 갈린다).
func test_no_global_random() -> void:
	seed(5)
	var want := randi()
	seed(5)
	var s := _storm()
	s.fall(Vector2.ZERO, 0.0, true)
	s.land_big(Vector2.ZERO, 100.0)
	s.arc(Vector2.ZERO, Vector2(80, 0))
	assert_int(randi()).is_equal(want)


## 벽력돌파 (28): 길을 따라 벼락 한 줄, 다 살면 비워진다. 하늘 기둥 겹은 쓰지 않는다 (낙뢰와 갈리게).
func test_dash_path_uses_its_own_layers_and_empties() -> void:
	var s := _storm()
	s.path_open(Vector2.ZERO, Vector2(200, 0), 110.0)
	s.path_run(Vector2.ZERO, Vector2(200, 0), 97.0)
	s.path_burn(Vector2.ZERO, Vector2(200, 0), 110.0)
	assert_int(s._runs.live()).is_equal(1)
	assert_int(s._trails.live()).is_equal(2)
	assert_int(s._big.live() + s._bolts.live()).is_equal(0)
	assert_vector(s._along(Vector2(10, 0), Vector2(200, 40)) * Vector2.RIGHT).is_equal_approx(Vector2(200, 40), Vector2(0.1, 0.1))
	s.field_tick(Vector2.ZERO, 200.0, Vector2.RIGHT, 97.0)  # 0장의 폭 (넓은 벼락부터는 달려간 획이 다시 번쩍인다)
	assert_int(s._bolts.live()).is_equal(0)  # 감전 지대: 하늘 벼락 없이 땅의 전기만 (벼락 길과 갈리게, 12-25)
	assert_int(s._cracks.live()).is_equal(3)
	assert_int(s._low.live()).is_equal(1)
	assert_int(s._runs.live()).is_equal(1)  # 감전 지대의 전기는 몸 위 겹에 없다 (적과 예고를 덮었다, 12-25)
	assert_object(s._low.get_parent()).is_same(s._under)
	s._process(GwStormLayer.WRAP)
	for l: GwStormLayer in [s._runs, s._low, s._trails, s._glow, s._sparks, s._crawl, s._bolts, s._cracks]:
		assert_int(l.live()).is_equal(0)
		assert_bool(l.visible).is_false()


## 감전 지대는 둥글게 맞는다: 넓은 벼락이면 튀는 자리도 원 안에 고르게 (길 위에만 있었다, 31).
func test_wide_field_sparks_cover_the_circle() -> void:
	var quarters := {}
	for n in 4:  # 네 번 치는 동안 (그림 없는 시험 기계에서는 놓인 자리를 되읽을 수 없어 셈을 본다)
		for i in 3:
			var at := GwStorm.field_spot(n * 2.4, i, float(i) * 0.5)
			assert_float(at.length()).is_between(0.49, 0.86)
			quarters[Vector2i(int(at.x > 0.0), int(at.y > 0.0))] = true
	assert_int(quarters.size()).is_equal(4)


## 넓은 벼락 넷: 타마다 다른 모양의 획(가운데 줄기 + 곁벼락 넷)이 같은 길에서만 번쩍이고, 사이에는 꺼진다 (32, 37).
func test_full_dash_is_one_stroke_on_its_path() -> void:
	var s := _storm()
	var a := Vector2.ZERO
	var b := Vector2(200, 0)
	var stroke := s.path_stroke(a, b, 160.0)
	for i in 4:
		s.path_beat(stroke, 160.0)
		assert_int(s._runs.live()).is_equal(5)
		assert_float(s._runs.data[(i * 5) % s._runs.data.size()].g).is_equal(float(stroke[1] + GwStormMesh.RUNS))
		s.field_tick(Vector2(100, 0), 212.0, Vector2.RIGHT, 212.0)  # 쾅이 식기 전 (획 없이)
		assert_int(s._low.live()).is_equal(0)  # 타 사이에 전기 지대가 겹쳐 그리지 않는다
		s._process(0.09)
		assert_int(s._runs.live()).is_equal(0)  # 다음 타(0.12초) 전에 졸병이 보인다
	s.path_run(a, b, 160.0, stroke)
	assert_array(s._last_run).is_equal(stroke)
	s.field_tick(Vector2(100, 0), 212.0, Vector2.RIGHT, 212.0)
	assert_int(s._runs.live() + s._low.live()).is_equal(5)
	s._process(0.51)
	s.field_tick(Vector2(100, 0), 212.0, Vector2.RIGHT, 212.0, 0.0, stroke)
	assert_int(s._runs.live() + s._low.live()).is_equal(1)
	assert_float(s._low.data[0].g).is_equal(float(stroke[1] + GwStormMesh.RUNS))
	var looks := {}
	for i in 3:  # 타마다 다른 모양, 같은 자리와 길이
		var again := GwStroke.again(stroke, i, 160.0)
		looks[again[1]] = true
		assert_vector((again[0] as Transform2D).x).is_equal((stroke[0] as Transform2D).x)
		assert_vector((again[0] as Transform2D).origin).is_equal((stroke[0] as Transform2D).origin)
	assert_int(looks.size()).is_equal(3)
	for p: Vector2 in GwStormMesh.trunk(stroke[1]):  # 줄기는 길에서 안 벗어난다
		assert_float(absf(((stroke[0] as Transform2D) * p).y)).is_less(50.0)


## 완성은 타 사이에도 꺼지지 않는다: 달린 줄기가 다음 타까지 남고, 새 획이 서면 비켜 둘을 넘지 않는다 (메인 12-27: 끊겨 보였다).
func test_the_trunk_stays_between_the_beats() -> void:
	var s := _storm()
	var stroke := s.path_stroke(Vector2.ZERO, Vector2(200, 0), 160.0)
	for i in 4:
		var at := s._runs._next
		s.path_beat(GwStroke.again(stroke, i, 160.0), 160.0, 0.12)
		assert_float(s._runs.data[at].a).is_between(GwStorm.HOLD, GwStorm.HOLD * 2.0 - 0.01)  # 남는 표시, 굵기는 그대로
		assert_float(floorf(s._runs.data[at].a) - GwStorm.HOLD).is_equal(roundf(GwStroke.beat_w(160.0) * 4.0))
		for f in 7:  # 0.12초
			s._process(0.12 / 7.0)
			assert_int(s._runs.live()).is_between(5, 10)
	s._process(0.1)
	assert_int(s._runs.live()).is_equal(0)


## 완성은 넷째 장의 그 벼락에 굵은 가지 넷을 더한 한 벌이고, 가지 끝까지 맞는 폭 안이다. 줄기는 넷째 장보다 가늘지 않다 (메인 12-27).
func test_the_finished_bolt_fills_the_width_and_stays_inside() -> void:
	var s := _storm()
	for w: float in [160.0, 190.0]:
		for length: float in [200.0, 300.0]:
			for i in GwStormMesh.RUNS:
				assert_float(GwStroke.reach(GwStroke.FULL + i, length, w)).is_between(w * 0.5 - 12.0, w * 0.5 - 4.0)
	for w: float in [110.0, 125.0, 142.0, 160.0]:  # 보통 난이도는 142에서 완성된다
		assert_float(GwStroke.run_w(w, GwStroke.FULL)).is_greater_equal(GwStroke.run_w(w))
	assert_float(GwStroke.run_w(160.0) / GwStroke.run_w(97.0)).is_equal_approx(1.5, 0.01)  # 넷째 장은 한 방이 1.5배 (37)
	assert_float(GwStroke.beat_w(160.0, GwStroke.FULL)).is_greater(GwStroke.beat_w(160.0) * 1.2)
	var stroke := s.path_stroke(Vector2.ZERO, Vector2(200, 0), 160.0, true)
	assert_bool(GwStroke.is_full(stroke)).is_true()
	assert_bool(GwStroke.is_full(GwStroke.again(stroke, 4, 160.0))).is_true()
	assert_array(GwStormMesh.trunk(stroke[1])).is_equal(GwStormMesh.trunk(stroke[1] - GwStroke.FULL))  # 남은 벼락의 줄 = 그 줄기
	s.path_run(Vector2.ZERO, Vector2(200, 0), 160.0, stroke, true)
	assert_int(s._runs.live()).is_equal(1)  # 31은 셋을 겹쳐 그렸다
	s._process(0.25)
	for n in 3:  # 감전 지대: 다음에 칠 때까지 끊기지 않는다
		s.field_tick(Vector2(100, 0), 212.0, Vector2.RIGHT, 160.0, 0.35, stroke)
		assert_int(s._low.live()).is_between(1, 2)
		s._process(0.35)
		assert_int(s._low.live()).is_equal(1)


## 완성도 0장의 그물을 쓴다: 가는 가지로 채우지 않는다 (멀리서 꼬불꼬불한 덩이로 보였다, 메인 12-27).
func test_the_finished_bolt_is_the_same_mesh() -> void:
	assert_int(int(GwStormMesh.SETS[&"run"])).is_equal(GwStormMesh.RUNS)
	assert_int(GwStormMesh.of(&"run").surface_get_array_len(0)).is_less(2200)  # 곁벼락 넷까지 (37)
	for i in GwStormMesh.RUNS:
		assert_float(GwStormMesh.half(&"run", GwStroke.FULL + i)).is_equal(GwStormMesh.half(&"run", i))


## 넓은 벼락의 곁벼락 (37): 장마다 하나, 떠나는 자리·끝이 저마다 다르고, 줄기에서 갈라져 맞는 폭의 끝까지 벌어지되 넘지 않는다.
func test_side_bolts_split_off_the_trunk_and_fill_the_width() -> void:
	var s := _storm()
	var arr := GwStormMesh.of(&"run").surface_get_arrays(0)
	var cards := 0
	for w: float in [97.0, 110.0, 125.0, 142.0, 160.0]:
		for turn in 3:
			var stroke := GwStroke.again(s.path_stroke(Vector2.ZERO, Vector2(200, 0), w), turn, w)
			assert_int(GwStroke.forks(w, stroke[1])).is_equal(cards)
			var far := 0.0
			var spans := {}
			for k in cards:
				var xf := GwStroke.fork(stroke, w, k)
				var root := GwStormMesh.fork_root(stroke[1], k)
				assert_vector(xf * Vector2(root.x, 0.0)).is_equal_approx((stroke[0] as Transform2D) * root, Vector2.ONE * 0.05)
				var ends := Vector2(INF, -INF)
				var top := Vector2.ZERO
				for i in arr[0].size():
					if absf(arr[Mesh.ARRAY_COLOR][i].a - 0.1 * (k + 1)) > 0.03 or int(floorf((arr[Mesh.ARRAY_TEX_UV][i].x + 2.0) / 4.0)) != int(stroke[1]) % GwStormMesh.RUNS:
						continue
					var at: Vector2 = xf * (arr[0][i] as Vector2)
					far = maxf(far, absf(at.y))
					top = at if absf(at.y) > absf(top.y) else top
					ends = Vector2(minf(ends.x, at.x), maxf(ends.y, at.x))
				assert_float(top.x).is_greater(ends.x + (ends.y - ends.x) * 0.65)  # 앞으로 갈수록 벌어진다 (다시 모이지 않는다)
				spans[Vector2i(ends / 10.0)] = true
			assert_int(spans.size()).is_equal(cards)
			if cards > 0:
				assert_float(far).override_failure_message("%s %s" % [w, far]).is_between(w * 0.42, w * 0.44)
		cards += 1
	assert_int(GwStroke.forks(160.0, GwStroke.FULL)).is_equal(0)
	s.path_run(Vector2.ZERO, Vector2(200, 0), 142.0)
	assert_int(s._runs.live()).is_equal(4)
	assert_array(range(4).map(func(i: int) -> int: return roundi(s._runs.data[i].b * 10.0))).is_equal([40, 41, 42, 43])


## 땅의 먹 얼룩은 넓은 벼락 패에도 이어지고 (폭만큼 넓게, 37), 완성에는 없다 (메인 12-27).
func test_the_soot_stays_with_the_wide_cards() -> void:
	var s := _storm()
	s.path_burn(Vector2.ZERO, Vector2(200, 0), 97.0)
	var bare := _soot(s)
	assert_int(bare).is_equal(1)
	for w: float in [110.0, 125.0, 142.0, 160.0]:
		var t := _storm()
		t.path_open(Vector2.ZERO, Vector2(200, 0), w)
		t.path_burn(Vector2.ZERO, Vector2(200, 0), w)
		assert_int(_soot(t)).is_equal(bare + 1)
	var full := _storm()
	full.path_open(Vector2.ZERO, Vector2(200, 0), 160.0, false)
	full.path_burn(Vector2.ZERO, Vector2(200, 0), 160.0, false)
	assert_int(_soot(full)).is_equal(0)
	assert_bool(((load(GW) as HeroData).kit.dash as ThunderTrailSkill).fills_road()).is_false()


## 그을음 (z 3)만 센다. 빛 웅덩이는 z 2.
func _soot(s: GwStorm) -> int:
	return Array(s._glow.data).filter(func(c: Color) -> bool: return is_equal_approx(c.b, 3.0)).size()


## 남은 벼락의 네 타: 갈수록 굵고 마지막이 가장 굵다. 가장 넓은 폭에서도 굵기가 셰이더의 표시(32·64)로 넘치지 않는다.
func test_the_four_strikes_grow() -> void:
	var w := ShockTrailZone.WIDEST
	var s := _storm()
	var stroke := s.path_stroke(Vector2.ZERO, Vector2(260, 0), w, true)
	var thick := []
	for n in ShockTrailZone.BEATS:
		s.path_rise(Vector2.ZERO, Vector2(260, 0), stroke, w, n, ShockTrailZone.BEATS)
		var a: float = s._runs.data[n].a
		assert_bool(floorf(a) >= GwStorm.BIG).is_equal(n == 3)
		assert_bool(fmod(floorf(a), GwStorm.BIG) >= GwStorm.HOLD).is_equal(n < 3)
		thick.append(fmod(floorf(a), GwStorm.HOLD))
	for n in 3:
		assert_float(thick[n]).override_failure_message(str(thick)).is_less(thick[n + 1] - 2.0)
	assert_int(s._cracks.live()).is_equal(3)


## 벽력돌파 완성: 앞 타들은 차츰 굵어지고 마지막 쾅이 뚜렷이 가장 굵다. 첫 타도 넷째 장의 타보다 가늘지 않고, 완성 전은 그대로다.
func test_the_finished_dash_swells_to_the_last() -> void:
	for w: float in [142.0, 160.0, 190.0]:
		var s := _storm()
		var stroke := s.path_stroke(Vector2.ZERO, Vector2(260, 0), w, true)
		var thick := []
		for i in 5:
			s.path_beat(GwStroke.again(stroke, i, w), w, 0.12, GwStroke.swell(stroke, i, 6))
			thick.append(fmod(floorf(s._runs.data[i].a), GwStorm.HOLD))
		s.path_run(Vector2.ZERO, Vector2(260, 0), w, GwStroke.again(stroke, 5, w), true, GwStroke.swell(stroke, 5, 6))
		thick.append(fmod(floorf(s._runs.data[5].a), GwStorm.HOLD))
		assert_bool(s._runs.data[5].a >= GwStorm.BIG).is_true()  # 굵기가 표시를 넘지 않았다
		for i in 5:
			assert_float(thick[i]).override_failure_message(str(thick)).is_less_equal(thick[i + 1])
		assert_float(thick[5]).override_failure_message(str(thick)).is_greater(thick[4] * 1.3)
		assert_float(thick[0]).is_greater_equal(roundf(GwStroke.beat_w(w) * 4.0))
	assert_float(GwStroke.swell([Transform2D(), 1], 5, 6)).is_equal(1.0)


## 완성·변형의 큰 벼락에는 모난 돌이 튀지 않는다 (먹 테가 벌집처럼 보였다). 0장에서 자란 것은 그대로.
func test_forms_throw_no_stones() -> void:
	var s := _storm()
	s.land_big(Vector2.ZERO, 100.0, true, false)
	s.land_again(Vector2.ZERO, 60.0, 2.0)
	s.path_rise(Vector2.ZERO, Vector2(200, 0), s.path_stroke(Vector2.ZERO, Vector2(200, 0), 200.0, true), 200.0, 3, 4)
	assert_int(s._stones.live()).is_equal(0)
	s.land_big(Vector2.ZERO, 100.0)
	assert_int(s._stones.live()).is_equal(1)
	var l := LightningSkill.new()
	l.leap_count = 3
	assert_bool(GwStorm.stony(l)).is_false()
	l.leap_count = 0
	l.pillar_strikes = 8
	assert_bool(GwStorm.stony(l)).is_false()


## 숨 멈춤 (34): 하늘에 남은 작은 벼락만 걷히고 큰 벼락은 그대로다. 그 뒤에 놓은 것은 다시 산다.
func test_hush_clears_the_small_bolts_only() -> void:
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	var s := GwStorm.of(fx)
	s.set_process(false)
	s.fall(Vector2.ZERO, GwStorm.FALL, false)
	s.fall(Vector2(40, 0), GwStorm.FALL, false)
	s.fall(Vector2.ZERO, GwStorm.FALL, true)
	GwStorm.hush(fx)
	assert_int(s._bolts.live()).is_equal(0)
	assert_bool(s._bolts.visible).is_false()
	assert_int(s._big.live()).is_equal(1)
	s.fall(Vector2.ZERO, GwStorm.FALL, false)
	assert_int(s._bolts.live()).is_equal(1)
	s._bolts.tick(1.0)
	assert_int(s._bolts.live()).is_equal(0)


## 큰 벼락이 닿는 순간 땅은 이미 갈라지기 시작했다 (바로 멈칫이 온다). 빛과 돌은 그 순간부터.
func test_the_ground_is_already_open_when_the_big_bolt_lands() -> void:
	var s := _storm()
	s._now = 1.0
	s.land_big(Vector2.ZERO, 100.0)
	assert_float(s._big_cracks.data[0].r).is_equal_approx(1.0 - GwStorm.OPEN, 0.0001)
	assert_float(s._shafts.data[0].r).is_equal_approx(1.0 - GwStorm.OPEN, 0.0001)
	assert_float(s._stones.data[0].r).is_equal_approx(1.0, 0.0001)


## 변형의 큰 벼락 (39): 기둥·솟는 빛·큰 불꽃은 몸 뒤 겹에, 작은 불꽃 하나만 몸 위에. 그 밖의 큰 벼락은 예전 겹 그대로.
func test_the_big_bolt_of_a_form_stands_behind_the_foe() -> void:
	for behind: bool in [true, false]:
		var s := _storm()
		s.fall(Vector2.ZERO, 0.0, true, false, 3, 1.0, 0.1, 0.0, behind)
		s.land_big(Vector2.ZERO, 100.0, false, false, behind)
		assert_int(s._big.live() + s._shafts.live() + s._burst.live()).is_equal(0 if behind else 3)
		assert_int(s._sparks.live()).is_equal(1 if behind else 3)
		assert_int(s._behind.values().reduce(func(n: int, l: GwStormLayer) -> int: return n + l.live(), 0)).is_equal(6 if behind else 0)
		for l: GwStormLayer in s._behind.values():
			assert_object(l.get_parent()).is_same(s._under)
