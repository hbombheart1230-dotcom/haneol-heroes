extends GdUnitTestSuite
## 한산 바람 색 시안 (12-28, 사용자 "순신이랑 적 스킬 색이나 모양이 좀 많이 비슷하던데… 특히 한산"): 휜 바람 그림의 모양·크기·시간은 그대로, 색만.

const OWN_COLOURS := ["tone", "dust_tint", "cut_tint"]


func test_new_fields_default_to_todays_look() -> void:
	var s := BossElementSet.new()
	assert_object(s.art_ramp).is_null()
	assert_bool(s.own_cone).is_false()
	assert_that(s.mark_tint).is_equal(Color.WHITE)
	assert_that(SkillVfxData.new().ground_art_tint).is_equal(Color.WHITE)
	assert_that(ElementStrokeData.new().cut_tint).is_equal(Color.WHITE)
	assert_object(FlipbookData.new().tone).is_null()
	assert_object(ElementStrokeData.new().tone).is_null()


## 색을 뺀 모든 값이 지금 바람과 같다 (메인: 자리·크기·움직임까지 그대로).
func test_only_colours_differ_from_todays_wind() -> void:
	for look in ["dry"]:
		for part in ["", "_troop"]:
			var now := load("res://data/vfx/element/waki_wind%s.tres" % part) as BossElementSet
			var new := load("res://data/vfx/element/waki_%s%s.tres" % [look, part]) as BossElementSet
			for slot in ["cone", "ring", "slam", "charge", "pull", "gather"]:
				var a: ElementStrokeData = now.get(slot)
				var b: ElementStrokeData = new.get(slot)
				assert_bool((a == null) == (b == null)).is_true()
				if a == null:
					continue
				for p in a.get_property_list():
					if p["usage"] & PROPERTY_USAGE_STORAGE and p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not OWN_COLOURS.has(p["name"]):
						assert_that(b.get(p["name"])).override_failure_message("%s%s %s %s" % [look, part, slot, p["name"]]).is_equal(a.get(p["name"]))
			assert_bool(new.own_cone).is_true()
			for p in now.get_property_list():  # 벌에 새 스위치가 생기면 (33 snug·tint_rest) 여기도 같이: 베낀 자료라 빠지기 쉽다
				if p["usage"] & PROPERTY_USAGE_STORAGE and p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and p["type"] in [TYPE_BOOL, TYPE_FLOAT, TYPE_INT, TYPE_STRING_NAME] and p["name"] != "own_cone":
					assert_that(new.get(p["name"])).override_failure_message("%s%s %s" % [look, part, p["name"]]).is_equal(now.get(p["name"]))


func test_swapped_pictures_take_the_ramp() -> void:
	var set := load("res://data/vfx/element/waki_dry.tres") as BossElementSet
	for key: Variant in set.art_swap:
		if set.art_swap[key] == null:
			continue
		var v := SkillVfxData.new()
		v.decal = key
		assert_object(set.swap_art(v).ramp).is_same(set.art_ramp)


## 중장 내려찍기의 번개 꼴 조각은 퍼지는 바람 자락으로.
func test_captain_slam_spreads_instead_of_lightning() -> void:
	var set := load("res://data/vfx/element/waki_dry_troop.tres") as BossElementSet
	var bolt := MoveVfxTable.data().vfx(&"칼1")
	var w := set.swap_art(bolt)
	assert_str(w.decal.resource_path).ends_with("wind_flagburst.png")
	assert_float(w.decal_size).is_equal(bolt.decal_size)
	assert_float(w.decal_time).is_equal(bolt.decal_time)
	assert_object(MoveVfxTable.data().vfx(&"칼2")).is_same(set.swap_art(MoveVfxTable.data().vfx(&"칼2")))


## 색은 띠 자료 하나로 갈아 끼운다: 획·한 장 그림·여러 장 소용돌이가 모두 hansan_tone을 본다.
func test_one_file_holds_the_colour() -> void:
	var tone := load("res://data/vfx/ramp/hansan_tone.tres") as Gradient
	assert_object((load("res://data/vfx/ramp/element_wind.tres") as VfxRamp).gradient).is_same(tone)
	assert_object((load("res://data/vfx/flipbook/waki_gale_dry.tres") as FlipbookData).tone.gradient).is_same(tone)
	for part in ["", "_troop"]:
		var set := load("res://data/vfx/element/waki_dry%s.tres" % part) as BossElementSet
		assert_object(set.cone.tone.gradient).is_same(tone)
		assert_object(set.art_ramp.gradient).is_same(tone)
	for c in tone.colors:  # 순백·옥색·쪽빛 없음
		assert_float(c.r).is_less(0.95)
		assert_float(c.b).is_less_equal(c.r + 0.01)


## 띠를 안 거치는 색(띠 표시·광폭 기운·고리·사슬·필살 빛·번짐)도 누런 기·푸른 기 없는 먹잿빛 (사용자 12-28: 모래색이 남아 있었다).
func test_colours_outside_the_ramp_are_ash_too() -> void:
	var seen := 0
	for path in ["res://data/vfx/band/waki.tres", "res://data/vfx/element/frenzy/waki_dry.tres", "res://data/vfx/element/waki_dry.tres",
			"res://data/vfx/element/waki_dry_troop.tres", "res://data/vfx/enemy/waki_fx.tres", "res://data/vfx/enemy/waki_chain_bite.tres",
			"res://data/enemies/frenzy_skill/waki.tres", "res://data/vfx/flipbook/waki_gale_dry_rim.tres"]:
		for line in FileAccess.get_file_as_string(path).split("\n"):
			var at := line.find(" = Color(")
			if at < 0:
				continue
			var c := str_to_var(line.substr(at + 3)) as Color
			if line.begins_with("dust_tint") or line.begins_with("cut_tint") or line.begins_with("mark_tint"):  # 푸른 기가 있는 그림에 곱하는 색: 곱한 뒤가 먹잿빛
				c = Color(c.r * 0.70, c.g * 0.789, c.b * 0.775)
			seen += 1
			assert_float(maxf(maxf(c.r, c.g), c.b) - minf(minf(c.r, c.g), c.b)).override_failure_message("%s %s" % [path, line]).is_less(0.04)
	assert_int(seen).is_greater(40)
	var blow := (load("res://data/combat/boss_frame_vfast.tres") as Resource).get("pilsal_blow_light") as Color
	assert_float(blow.r - blow.b).is_less(0.04)


## 돌진 덧타의 띠 그림(검은 몸 + 흰 불꽃)도 바람 색 띠로 물든다 (12-28 화면에서 찾음).
func test_dash_strip_takes_the_ramp() -> void:
	var fx := load("res://data/vfx/enemy/waki_fx.tres") as EnemyFxSet
	for kind in [EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.THRUST]:
		assert_object(fx.strike[kind].ramp).is_same(load("res://data/vfx/ramp/element_wind.tres"))
