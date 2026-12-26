extends GdUnitTestSuite
## 세종 패 v4의 크기 (12-24 밤 규칙): 패 0장 = 26의 2단계 (경지만으로 오르던) 크기 이상, 4단계 + 넓게 3장 = 둥근 끝 340, 넓게는 어느 단계에서도 헛패가 아님.
## 정음진 글자 크기·회전·지속은 패로도 그대로. 표 줄: [sj-size] (판정 값), [sj-hit] (실제로 쳐서 닿은 끝·맞은 수, 졸병 스물넷).

const Lib := preload("res://tests/hero_balance_lib.gd")
const WIDE := {"tap": "jeong_wide", "dash": "meteor_wide", "charge": "star_dmg", "counter": "sundial_long"}
const SLOT := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE, "counter": SkillCaster.Slot.COUNTER}
## 26에서 패 없이 경지만으로 오르던 크기 (바탕 × 1.0, 끝 340).
const FIRST := {"tap": 110.0, "dash": 130.0, "charge": 62.0, "counter": 289.0}  # 해시계만 0.85배로 시작 (30: 처음부터 화면 끝이라 넓게가 안 보였음)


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
	d.vfx_level = SkillRows.level_for(n, stage)  # 두 줄 셈 (30): 넓게 n장, 많이 stage장
	var out := g.scaled_def(d)
	rig.teardown()
	return out


## 넓게가 키우는 값.
func _main(slot: String, d: SkillDef) -> float:
	if slot == "tap":  # 정음진은 바깥 끝 (고리 + 글자 + 띠)
		return float(d.get("radius")) + float(d.get("glyph_hit_radius")) + float(d.get("wide_px"))
	return float(d.get({"dash": "radius", "charge": "line_width", "counter": "slow_time"}[slot]))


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


func test_no_cards_not_smaller_than_26() -> void:
	for slot: String in FIRST:
		var d := await _def(slot, 0, 0)
		var v := float(d.get("line_width" if slot == "charge" else "radius"))
		assert_float(v).override_failure_message("%s %.1f" % [slot, v]).is_greater_equal(FIRST[slot] - 0.1)


## 넓게 3장(2단계)이면 그림이 패 없을 때보다 25% 넘게 커 보인다. 해시계는 지름이 이미 화면 끝이라 적 머리 위 바늘이 커진다.
func test_wide_three_looks_bigger() -> void:
	for slot: String in WIDE:
		var v: Array[float] = []
		for c: Array in [[0, 0], [1, 1], [2, 3]]:
			var d := await _def(slot, c[0], c[1])
			v.append((d as ConstellationSkill).thick() if slot == "charge" else (float(d.get("radius")) + float(d.get("wide_px")) if slot == "tap" else float(d.get("mark_size" if slot == "counter" else "radius"))))
		print("[sj-look] %s 0장 %.2f 1장 %.2f 3장 %.2f = %.2f배" % [slot, v[0], v[1], v[2], v[2] / v[0]])
		assert_float(v[2] / v[0]).override_failure_message(slot).is_greater_equal(1.25)
		assert_float(v[1]).is_greater(v[0])


## 성좌진 세기: 26은 패 없이도 2단계 몫(1.2배)까지 저절로 올랐다.
func test_no_cards_charge_power_as_26() -> void:
	var sk := (load("res://data/heroes/sejong.tres") as HeroData).kit.charge as ConstellationSkill
	assert_float(sk.charge_scaling.growth_damage[0]).is_greater_equal(1.2)
	assert_float(sk.thick()).is_equal_approx(1.0, 0.001)


func test_top_with_wide_reaches_the_edge() -> void:
	var tap := await _def("tap", 4, 4)  # 정음진 넓게는 고리를 옮기지 않고 바깥 띠(wide_px)가 두꺼워진다 (31): 끝 = 반지름 + 글자 + 띠
	var r := float(tap.get("radius"))
	var g := float(tap.get("glyph_hit_radius"))
	assert_float(r + g + GlyphWideBand.capped(r, g, float(tap.get("wide_px")))).is_equal_approx(272.0, 1.0)
	assert_float(float((await _def("counter", 4, 4)).get("radius"))).is_between(335.0, 340.5)


## 유성은 화면 끝까지 가지 않는다 (사용자 12-26): 넓게 장마다 130·143·157·172·188.
func test_the_meteor_grows_to_the_24_size() -> void:
	var want := [130.0, 143.0, 157.0, 172.0, 188.0]
	for n in 5:
		var s := await _def("dash", 4, n)
		assert_float(float(s.get("radius"))).is_equal_approx(want[n], 0.5)
		assert_float(float(s.get("fall_size"))).override_failure_message("넓게 %d: 떨어지는 별 그림" % n).is_between(215.0, 236.0)  # 넓게 골라도 그림이 줄지 않는다


## 줄어든 별의 몫은 졸병과 대장이 따로 받는다. 0장은 그대로.
func test_the_smaller_meteor_makes_up_for_its_size() -> void:
	for n in 5:
		var s := await _def("dash", 0, n) as MeteorSkill
		for foe: Array in [["waegun_soldier", true], ["boss_general", false]]:
			var e: Enemy = auto_free(Enemy.new())
			e.data = load("res://data/enemies/%s.tres" % foe[0])
			assert_float(s.crowd_share(e)).is_equal_approx(s.crowd_by_wide[n] if foe[1] else s.boss_by_wide[n], 0.001)
		assert_bool(s.crowd_by_wide[n] > 1.0).is_equal(n > 0)


## 떠도는 별이 함께 돌면 본 별의 졸병 몫은 작은 값, 변형을 고르면 넓게 장 수의 값.
func test_the_worn_orbit_uses_its_own_troop_share() -> void:
	var s := (await _def("dash", 4, 4)).duplicate() as MeteorSkill
	var e: Enemy = auto_free(Enemy.new())
	e.data = load("res://data/enemies/waegun_soldier.tres")
	s.orbit_stars = 3
	assert_float(s.crowd_share(e)).is_equal_approx(s.crowd_orbit, 0.001)
	var boss: Enemy = auto_free(Enemy.new())
	boss.data = load("res://data/enemies/boss_general.tres")
	assert_float(s.crowd_share(boss)).is_equal(1.0)  # 완성의 대장은 더하지 않는다
	s.rain_ratio = 0.8
	assert_float(s.crowd_share(e)).is_equal_approx(s.crowd_by_wide[4], 0.001)


## 정음진 바깥 끝 156·180·207·238·272, 성좌진 줄 폭 62·72·83·96·110 (별 터짐은 31 그대로), 메인 12-26.
func test_ring_edge_and_line_width_by_wide_card() -> void:
	var ends := [156.0, 180.0, 207.0, 238.0, 272.0]
	var lines := [62.0, 72.0, 83.0, 96.0, 110.0]
	for n in 5:
		var tap := await _def("tap", 4, n) as JeongeumSkill
		assert_float(tap.radius + tap.glyph_hit_radius + tap.wide_px).is_equal_approx(ends[n], 0.6)
		assert_float((await _def("charge", 4, n) as ConstellationSkill).line_width).is_equal_approx(lines[n], 0.6)


func test_wide_card_never_wasted() -> void:
	for slot: String in WIDE:
		for stage: int in [0, 1, 2, 3, 4]:
			var last := 0.0
			for n in 5:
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
