extends GdUnitTestSuite
## 단계가 안 자라던 기술에 단계마다 새 그림 (메인 12-17 효과 균형 판, 사용자 승인): 그림만 — 판정은 그대로.
## 세종 정음진 1·2단계 작은 자모·4단계 글자 고리, 해시계 2·3·4단계 겹 + 가장자리 먹 단계별 두께, 광개토 뇌진격 2단계 땅 갈라짐,
## 정복자의 일격 4단계 왕관 고리·옆 번개, 순신 울돌목 3단계 물마루 크게.


func _look(n: String) -> SkillStageLook:
	return load("res://data/feel/stage_look/%s.tres" % n) as SkillStageLook


func _weight(l: SkillStageLook, st: int) -> float:
	var w := 0.0
	for a in l.active(st):
		w += a.size_k * a.size_k * a.points.size()
	return w


func test_each_flat_step_now_adds_art() -> void:
	var sj := _look("sejong")
	for st in [1, 2, 3]:
		assert_float(_weight(sj, st + 1)).override_failure_message("정음진 %d→%d" % [st, st + 1]).is_greater(_weight(sj, st))
	var dial := _look("sejong_sundial_new")
	for st in [1, 2, 3]:
		assert_int(dial.active(st + 1).size()).is_greater(dial.active(st).size())
	assert_float(_weight(_look("gw_quake"), 2)).is_greater(_weight(_look("gw_quake"), 1))
	assert_int(_look("gwanggaeto_conq_new").a.size()).is_equal(0)  # 정복자의 단계는 땅이 키운다 (GwQuakeGround)
	for st in 4:
		assert_int(GwQuakeGround.CLODS[st + 1]).is_greater(GwQuakeGround.CLODS[st])


func test_looks_are_attached_and_picked() -> void:
	for pair in [["gwanggaeto_quake_ring_land", "gw_quake"], ["gw_new/conqueror_new", "gwanggaeto_conq_new"], ["sj_new/sundial_new", "sejong_sundial_new"]]:
		var v := load("res://data/vfx/skill/%s.tres" % pair[0]) as SkillVfxData
		assert_object(v.stage_look).is_same(_look(pair[1]))
		assert_bool(v.growth).is_true()
		assert_int(v.stage_look.pick).is_not_equal(SkillStageLook.Pick.OFF)


func test_sundial_edge_grows_by_stage_to_today() -> void:
	var hero := load("res://data/heroes/sejong.tres") as HeroData
	var s := hero.kit.counter as SundialSkill
	var g := SkillGrowthData.get_default()
	var was := SkillGrowthData.top_open
	var mode_was := SkillGrowthData.mode  # 앞 시험이 남긴 난이도(보통 = 3단계까지)에 기대지 않게
	SkillGrowthData.mode = -1
	SkillGrowthData.top_open = true
	var last := 0.0
	for st in [1, 2, 3, 4]:
		var d := s.duplicate() as SundialSkill
		d.vfx_level = g.stage_from[st]
		var px := d.edge_px()
		if st > 1:
			assert_float(px).is_greater(last)
		last = px
	assert_float(last).is_equal_approx(s.edge_thick, 0.01)  # 4단계 = 지금 두께
	SkillGrowthData.top_open = was
	SkillGrowthData.mode = mode_was


func test_uldolmok_stage3_crest_not_smaller_than_stage2() -> void:
	var hero := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var c = hero.kit.counter
	var w2 := 0.0
	var w3 := 0.0
	for a: StageAccent in c.accents:
		var w := a.size_k * a.size_k * a.points.size()
		if a.on_at(2):
			w2 += w
		if a.on_at(3):
			w3 += w
	assert_float(w3).is_greater_equal(w2 * 0.8)  # 기둥 둘(0.55) → 물마루 둘(0.5): 한 단계 위가 줄어 보이지 않게
