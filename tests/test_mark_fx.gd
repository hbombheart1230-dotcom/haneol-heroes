extends GdUnitTestSuite
## 맞는 까닭이 보이게 (12-22 메인): 띠 표시는 띠를 따라, 원 여럿은 원마다, 부르기 박자는 대장 몸 쪽에만.

## 양옆 띠를 실제로 쓰는 대장 열 명 (EnemyData.boss_feel). 중장 넷(gu_khitan_chief 등)은 옛 Boss_feel 칸에 이름만 남았고 쓰지 않는다.
const FLANKED := ["boss_general", "chochungdo2_mantis", "four_garrisons_chief", "mukpodo_squirrel", "myeongnyang_kurushima",
	"noryang_shimazu", "silla_relief_chief", "tsushima_pirate_chief", "waegun_commander", "yodong_murongxi"]


func _e(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


func _attacks(d: EnemyData) -> Array:
	var out: Array = []
	var seen := {}
	var todo: Array = [d]
	while not todo.is_empty():
		var r: Variant = todo.pop_back()
		if r is Array:
			todo.append_array(r)
			continue
		if not r is Resource or seen.has(r) or (r as Resource).get_script() == null or (r is EnemyData and r != d):
			continue
		seen[r] = true
		if r is EnemyAttackData:
			out.append(r)
		for pr in (r as Resource).get_property_list():
			if pr["usage"] & PROPERTY_USAGE_STORAGE:
				var v: Variant = (r as Resource).get(pr["name"])
				if v is Array or v is Resource:
					todo.append(v)
	return out


## 양옆 띠를 쓰는 대장급은 모두 그을 띠 그림이 있다.
func test_every_flanked_commander_has_a_band_picture() -> void:
	var fl := load("res://data/combat/lane_flanks.tres") as BossMarkData
	assert_bool(fl.band_fx).is_false()  # 그림이 정해질 때까지 끔 (12-22: 붓 획 줄이 빗살처럼 보임)
	for id: String in FLANKED:
		var d := _e(id)
		if id == "noryang_shimazu":  # 12-23: 제 그림(불티)만 다르고 판정·예고 값은 공용과 같다
			_same_but_picture(d.boss_feel.lane_flanks, fl)
			continue
		assert_object(d.boss_feel.lane_flanks).override_failure_message(id).is_same(fl)
		var v := BandMarkFx.pick(d.attack_fx)
		assert_object(v).override_failure_message(id).is_not_null()
		assert_object(v.strip_at(0.0)).override_failure_message(id).is_not_null()
		var el := d.attack_fx.element
		assert_bool([el.cone, el.gather, el.pull].any(func(s: ElementStrokeData) -> bool: return s != null and s.body_tex == v.strip)) \
				.override_failure_message(id).is_true()  # 제 원소 붓 획 (돌진·올가미 그림을 나란히 놓으면 물건처럼 읽혔다)


## 줄들이 띠 폭을 딱 채우고 밖으로 안 나간다.
func test_lanes_fill_the_band_exactly() -> void:
	for w: float in [90.0, 220.0, 240.0, 320.0]:
		var ls := BandMarkFx.lanes(Vector2(10, 20), Vector2.RIGHT, 400.0, w)
		assert_int(ls.size()).is_between(1, BandMarkFx.LANES_MAX)
		var lo := INF
		var hi := -INF
		var sum := 0.0
		for l in ls:
			assert_vector(l["a"] as Vector2).is_equal_approx(Vector2(-190, (l["a"] as Vector2).y), Vector2(0.01, 0.01))
			assert_vector(l["b"] as Vector2).is_equal_approx(Vector2(210, (l["a"] as Vector2).y), Vector2(0.01, 0.01))
			lo = minf(lo, (l["a"] as Vector2).y - float(l["w"]) * 0.5)
			hi = maxf(hi, (l["a"] as Vector2).y + float(l["w"]) * 0.5)
			sum += float(l["w"])
		assert_float(lo).is_equal_approx(20.0 - w * 0.5, 0.01)
		assert_float(hi).is_equal_approx(20.0 + w * 0.5, 0.01)
		assert_float(sum).is_equal_approx(w, 0.01)
	assert_array(BandMarkFx.lanes(Vector2.ZERO, Vector2.RIGHT, 0.0, 100.0)).is_empty()  # 감춘 표시(길이 0)는 안 그림


func test_band_strip_is_short_and_plain() -> void:
	var src := BandMarkFx.pick(_e("noryang_shimazu").attack_fx)
	var v := BandMarkFx.light(src)
	assert_object(v).is_not_same(src)
	assert_float(v.strip_time).is_less_equal(0.35)
	assert_bool(v.has_ink_shadow()).is_false()
	assert_object(v.strip_light).is_null()


## 원 여덟: 원마다 한 장, 그림 끝 = 원 끝, 가운데 고리는 없음.
func test_circle_volleys_burst_on_each_circle() -> void:
	var seen := 0
	for id: String in ["silla_relief_chief", "jurchen_chieftain"]:
		var d := _e(id)
		for a: EnemyAttackData in _attacks(d):
			if a.marks == null or a.marks.shape != BossMarkData.Shape.CIRCLE or a.marks.count < 7:
				continue
			seen += 1
			assert_object(a.strike_vfx).override_failure_message(id).is_null()
			assert_bool(a.marks.top_floor).is_true()
			var v := EnemyAttackFx.framed(BossElementFx.swap_any(d.attack_fx, d.attack_fx.mark_vfx(a.marks.top_vfx, a.marks.hero_top_vfx)), d.attack_fx)
			assert_object(v).override_failure_message(id).is_not_null()
			var pl := FxCoverage.plan(v, 0, a.marks.radius * d.attack_fx.boost(), SkillStageFeel.get_default(), 660.0)
			assert_float(float(pl["size"]) * 0.5 * 0.9).override_failure_message(id).is_equal_approx(a.marks.radius, 1.5)
			assert_bool(v.stack == null or not v.stack.enabled).override_failure_message(id).is_true()  # 원마다 한 장 (그리기)
	assert_int(seen).is_equal(5)


## 부르기 박자 둘만 신호로 줄고, 맞는 기술·표시 기술은 그대로.
func test_only_harmless_calls_become_signals() -> void:
	var calls: Array[String] = []
	for id: String in ["four_garrisons_chief", "boss_general", "silla_relief_chief", "jurchen_chieftain", "yodong_murongxi", "tsushima_pirate_chief"]:
		for a: EnemyAttackData in _attacks(_e(id)):
			if BossCallFx.is_call(a) and not a.strike_vfx.resource_path.ends_with("/no_picture.tres"):  # 그림 없음(30, 오시와케 징 뒤 방패: 솟는 방패가 그림)은 신호가 아니다
				calls.append(id)
				var v := BossCallFx.look(a.strike_vfx)
				assert_bool(v.fit_exact and v.stack == null and v.piece_count == 0 and v.count == 0).is_true()
	# 오시와케 징·방패는 뺌 (12-24): 신호 그림 대신 진짜 방패가 땅에서 솟는다 (BossShieldArt)
	assert_array(calls).contains_exactly_in_any_order(["four_garrisons_chief", "boss_general"])
	var p := BossCallFx.plan(Vector2(5, 6), Vector2.RIGHT, 40.0)
	assert_vector(p["pos"] as Vector2).is_equal(Vector2(5, 6))
	assert_float(float(p["fit"])).is_equal(60.0)


func _same_but_picture(own: BossMarkData, fl: BossMarkData) -> void:
	for pr in fl.get_property_list():
		var n: String = pr["name"]
		if pr["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and pr["usage"] & PROPERTY_USAGE_STORAGE \
				and n != "band_fx" and not n.begins_with("scatter_"):
			assert_that(own.get(n)).override_failure_message("시마즈 양옆 띠 %s" % n).is_equal(fl.get(n))
	assert_bool(own.band_fx).is_true()
	assert_object(own.scatter_tex).is_not_null()
	assert_object(own.top_vfx).is_null()
	var bits := BandScatterFx.bits(250.0, own.band_width, own.scatter_count, own.scatter_size, own.scatter_edge, own.scatter_turn)
	var ends := 0
	for b in bits:
		for at: Vector2 in [b["from"], b["to"]]:
			assert_float(absf(at.x)).is_less_equal(125.0 - own.scatter_edge + 0.01)
			assert_float(absf(at.y)).is_less_equal(own.band_width * 0.5 - own.scatter_edge + 0.01)
		ends += int((b["to"] as Vector2).x > 70.0)
	assert_int(ends).is_less(own.scatter_count / 2)  # 띠 끝 한 줄로 쌓이지 않는다
