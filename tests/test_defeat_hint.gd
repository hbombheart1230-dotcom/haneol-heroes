extends GdUnitTestSuite
## 쓰러짐 화면 안내 (DefeatHint·HomeSummonButton.defeat_lines): 원정에서 안 불렀을 때만.


func test_lines_only_when_offered_and_never_used() -> void:
	var l := DefeatHint.summon_lines(true, false, "순신")
	assert_int(l.size()).is_equal(2)
	assert_str(l[0]).is_equal("이번엔 순신을 부르지 못했습니다")  # 받침 있음 → 을
	assert_str(l[1]).contains("둥근 단추")  # 다시 차는 규칙이 바뀌어 "충전" 말을 뺌 (12-24)
	assert_int(DefeatHint.summon_lines(true, true, "순신").size()).is_equal(0)  # 불렀으면 없음
	assert_int(DefeatHint.summon_lines(false, false, "순신").size()).is_equal(0)  # 원정이 아니면 없음
	assert_int(DefeatHint.summon_lines(true, false, "").size()).is_equal(0)  # 이름을 모르면 없음


func test_object_particle_follows_the_last_syllable() -> void:
	assert_str(DefeatHint.object_particle("순신")).is_equal("을")
	assert_str(DefeatHint.object_particle("세종")).is_equal("을")
	assert_str(DefeatHint.object_particle("사임당")).is_equal("을")
	assert_str(DefeatHint.object_particle("광개토")).is_equal("를")
	assert_str(DefeatHint.object_particle("")).is_equal("를")
	assert_str(DefeatHint.object_particle("abc")).is_equal("를")  # 한글이 아니면
	assert_str(DefeatHint.summon_lines(true, false, "광개토")[0]).is_equal("이번엔 광개토를 부르지 못했습니다")


func test_text_is_korean_without_numbers() -> void:
	for line in DefeatHint.summon_lines(true, false, "세종"):
		var w := UiStyle.BODY_FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		assert_float(w).override_failure_message("너무 긴 줄: %s (%d px)" % [line, w]).is_less_equal(560.0)  # 결과 판 폭 600 안
		for bad in ["1번", "2번", "3번"]:
			assert_bool(line.contains(bad)).is_false()


class FakeMain extends Node:
	var state: GameState


func test_button_gives_lines_only_after_a_defeat() -> void:
	var b: HomeSummonButton = auto_free(HomeSummonButton.new())
	var m: FakeMain = auto_free(FakeMain.new())
	b.main = m
	b.rules.home = load("res://data/heroes/yi_sun_sin.tres")
	assert_int(b.defeat_lines().size()).is_equal(0)  # 상태 없음
	m.state = GameState.new(60.0)
	b.offered = true
	assert_int(b.defeat_lines().size()).is_equal(0)  # 아직 판 중
	m.state.result = GameState.Result.DEFEAT
	assert_int(b.defeat_lines().size()).is_equal(2)  # 쓰러졌고 안 불렀다
	b.used = true
	assert_int(b.defeat_lines().size()).is_equal(0)  # 불렀으면 없음
	b.used = false
	m.state.result = GameState.Result.VICTORY
	assert_int(b.defeat_lines().size()).is_equal(0)  # 이겼으면 없음


func test_cause_line_names_the_most_frequent_hit() -> void:
	var log := HitLog.new()
	assert_str(DefeatHint.cause_line(log)).is_empty()  # 한 번도 안 맞음
	assert_str(DefeatHint.cause_line(null)).is_empty()
	for c in [&"contact", &"arrow", &"arrow", &"contact", &"arrow"]:
		log.note(c)
	assert_str(String(log.top())).is_equal("arrow")
	assert_str(DefeatHint.cause_line(log)).is_equal("가장 많이 맞은 것: 날아온 화살 (3회)")
	log.note(&"contact")
	log.note(&"contact")  # 3 대 3: 마지막에 맞은 쪽
	assert_str(String(log.top())).is_equal("contact")
	var unknown := HitLog.new()
	unknown.note(&"unknown_cause")
	assert_str(DefeatHint.cause_line(unknown)).is_empty()  # 모르는 원인은 안 적는다


func test_cause_line_fits_the_panel_and_has_no_ordinal_or_loanwords() -> void:
	for k in DefeatHint.CAUSE_LABELS:
		var log := HitLog.new()
		for i in 12:
			log.note(k)
		var line := DefeatHint.cause_line(log)
		assert_float(UiStyle.BODY_FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x).is_less_equal(560.0)
		for bad in ["1번", "2번", "3번", "4번"]:
			assert_bool(line.contains(bad)).is_false()


func test_player_records_what_hit_it() -> void:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = ResourceLoader.load("res://data/heroes/yi_sun_sin.tres") as HeroData
	add_child(p)
	assert_bool(p.apply_hit(5, &"arrow")).is_true()
	assert_int(p.hit_log.total).is_equal(1)
	assert_int(int(p.hit_log.counts[&"arrow"])).is_equal(1)
