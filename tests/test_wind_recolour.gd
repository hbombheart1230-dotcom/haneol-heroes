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
