extends GdUnitTestSuite
## 세종 패 v4의 크기 (12-24 밤 규칙): 패 0장 = 26의 첫 물결 크기 이상, 4단계 + 넓게 3장 = 둥근 끝 340, 넓게는 어느 단계에서도 헛패가 아님.
## 정음진 글자 크기·회전·지속은 패로도 그대로. 표 줄: [sj-size] (판정 값), [sj-hit] (실제로 쳐서 닿은 끝·맞은 수, 졸병 스물넷).

const Lib := preload("res://tests/hero_balance_lib.gd")
const WIDE := {"tap": "jeong_wide", "dash": "meteor_wide", "charge": "star_dmg", "counter": "sundial_long"}
const SLOT := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE, "counter": SkillCaster.Slot.COUNTER}
## 26의 첫 물결 크기 (바탕 × 0.88, 끝 340).
const FIRST := {"tap": 96.8, "dash": 114.4, "charge": 54.56, "counter": 316.8}


func after_test() -> void:
	BossSim.reset_globals()


## 그 단계 + 넓게 n장의 판정 값.
func _def(slot: String, stage: int, n: int) -> SkillDef:
	var rig = await Lib.make(self, "sejong", {"level": 1, "stacks": {}}, 11, 0.2, {WIDE[slot]: n} if n > 0 else {})
	var g := SkillGrowthData.get_default()
	SkillGrowthData.top_open = true
	SkillGrowthData.mode = 2
	CardFree.cap_all = true
	var d: SkillDef = (rig.caster.kit.get(slot) as SkillDef).duplicate()
	d.vfx_level = g.stage_from[stage]
	var out := g.scaled_def(d)
	rig.teardown()
	return out


## 넓게가 키우는 값.
func _main(slot: String, d: SkillDef) -> float:
	return float(d.get({"tap": "radius", "dash": "radius", "charge": "line_width", "counter": "slow_time"}[slot]))


func test_size_table() -> void:
	for slot: String in WIDE:
		for stage: int in [0, 1, 2, 3, 4]:
			for n: int in [0, 3]:
				var d := await _def(slot, stage, n)
				var s := ""
				for p in ["radius", "glyph_hit_radius", "line_width", "splash_radius", "slow_time", "reach", "steer_max_reach", "glyph_scale", "spin", "duration"]:
					if p in d:
						s += " %s=%.1f" % [p, float(d.get(p))] if p != "glyph_scale" else " %s=%.3f" % [p, float(d.get(p))]
				print("[sj-size] %s stage=%d wide=%d%s" % [slot, stage, n, s])
	assert_bool(true).is_true()


func test_hit_table() -> void:
	var g := SkillGrowthData.get_default()
	for slot: String in WIDE:
		for c: Array in [[0, 0], [1, 0], [2, 0], [2, 3], [4, 3]]:
			var cfg := {"level": 1, "vfx": g.stage_from[c[0]], "cap": true, "mode": 2, "cards": {WIDE[slot]: c[1]} if c[1] > 0 else {}}
			var r: Array = await Lib.reach_one(self, "sejong", cfg, SLOT[slot])
			print("[sj-hit] %s stage=%d wide=%d far=%.0f line=%d crowd=%d" % [slot, c[0], c[1], float(r[0]), int(r[1]), int(r[2])])
	assert_bool(true).is_true()


func test_no_cards_not_smaller_than_first_wave_of_26() -> void:
	for slot: String in FIRST:
		var d := await _def(slot, 0, 0)
		var v := float(d.get("line_width" if slot == "charge" else "radius"))
		assert_float(v).override_failure_message("%s %.1f" % [slot, v]).is_greater_equal(FIRST[slot] - 0.1)


func test_top_with_wide_reaches_the_edge() -> void:
	var tap := await _def("tap", 4, 3)
	assert_float(float(tap.get("radius")) + float(tap.get("glyph_hit_radius"))).is_between(335.0, 340.5)
	assert_float(float((await _def("dash", 4, 3)).get("radius"))).is_between(335.0, 340.5)
	assert_float(float((await _def("counter", 4, 0)).get("radius"))).is_between(335.0, 340.5)


func test_wide_card_never_wasted() -> void:
	for slot: String in WIDE:
		for stage: int in [0, 1, 2, 3, 4]:
			var last := 0.0
			for n in 4:
				var v := _main(slot, await _def(slot, stage, n))
				assert_float(v).override_failure_message("%s 단계%d 넓게%d %.1f" % [slot, stage, n, v]).is_greater(last * 1.02)
				last = v


func test_letter_size_spin_time_stay() -> void:
	for stage: int in [0, 2, 4]:
		for n: int in [0, 3]:
			var d := await _def("tap", stage, n)
			assert_float(float(d.get("glyph_scale"))).is_equal_approx(0.525, 0.0001)
			assert_float(float(d.get("spin"))).is_equal_approx(1.9, 0.0001)
			assert_float(float(d.get("duration"))).is_equal_approx(2.5, 0.0001)
