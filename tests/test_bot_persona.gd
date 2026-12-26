extends GdUnitTestSuite
## 봇 12 (12-24): 집단 뽑기 (BotPersona) · 그때그때 상태 (BotMood) · 엄지와 시간 감각 (BotThumb) · 갈래 모으는 패 손의 순수 시험.
## 지키는 것: 같은 번호 = 같은 사람, 값이 표 범위 안, 끝 사람 넷, 이름 붙은 손은 봇 12 칸이 없어 예전 그대로.


func test_same_index_is_the_same_person_and_in_range() -> void:
	for i in BotPersona.N:
		var a := BotPersona.sample(i)
		assert_str(str(a)).is_equal(str(BotPersona.sample(i)))
		for k: String in ["tw", "tjit", "flick_fail", "aim_err", "miss", "crowd", "walk_p", "walk_err", "read_p", "panic", "mood_t", "potion_low", "fatigue", "tap_gap"]:
			var ax: Array = BotPersona.AXES[k]
			assert_float(float(a[k])).is_between(float(ax[0]) - 0.001, float(ax[1]) + 0.001)
		assert_float(float(a["react"][0])).is_greater_equal(0.15)
		assert_bool(a["dash_atk"] in ["off", "full", "spam"]).is_true()
		assert_bool(a["cards"] in ["random", "branch", "damage"]).is_true()
		assert_float(float(a["first"][1])).is_less(float(a["first"][0]))


func test_names() -> void:
	assert_int(BotPersona.index_of("persona:7")).is_equal(7)
	assert_int(BotPersona.index_of("persona7")).is_equal(7)
	assert_int(BotPersona.index_of("persona:25")).is_equal(-1)
	assert_int(BotPersona.index_of("persona24")).is_equal(BotPersona.MID)
	assert_int(BotPersona.index_of("human")).is_equal(-1)
	assert_bool(BotProfile.has("persona:0")).is_true()
	assert_bool(BotProfile.has("persona:x")).is_false()


func test_end_people_sit_at_the_tails() -> void:
	assert_float(BotPersona.factors(20).x).is_equal_approx(BotPersona.TAIL, 0.001)
	assert_float(BotPersona.factors(21).x).is_equal_approx(-BotPersona.TAIL, 0.001)
	assert_float(BotPersona.factors(22).y).is_equal_approx(BotPersona.TAIL, 0.001)
	assert_float(BotPersona.factors(23).y).is_equal_approx(-BotPersona.TAIL, 0.001)
	# 잘하는 끝은 못하는 끝보다 빨리 알아채고 덜 놓치고 덜 헛튕긴다
	for k: String in ["react_mu", "miss", "flick_fail", "tjit", "aim_err"]:
		assert_float(BotPersona.axis(20, k)).is_less(BotPersona.axis(21, k))
	# 가운데 사람 (실력 층의 보통): 반응·놓침이 두 끝 사이, 잡음 없음
	for k: String in ["react_mu", "miss", "flick_fail", "tjit", "aim_err"]:
		assert_float(BotPersona.axis(BotPersona.MID, k)).is_between(BotPersona.axis(20, k), BotPersona.axis(21, k))
	# 욕심 많은 끝은 마구 내닫아 치고 덜 걷는다
	assert_str(BotPersona.sample(22)["dash_atk"]).is_equal("spam")
	assert_str(BotPersona.sample(23)["dash_atk"]).is_equal("off")
	assert_float(BotPersona.axis(22, "walk_p")).is_less(BotPersona.axis(23, "walk_p"))


func test_population_covers_habits() -> void:
	var atk := {}
	var cards := {}
	var mu := 0.0
	for i in BotPersona.N:
		var a := BotPersona.sample(i)
		atk[a["dash_atk"]] = true
		cards[a["cards"]] = true
		mu += BotPersona.axis(i, "react_mu") / BotPersona.N
	assert_int(atk.size()).is_equal(3)
	assert_int(cards.size()).is_equal(3)
	assert_float(mu).is_between(0.40, 0.52)  # [연구] 선택 반응 + 터치 0.35~0.5초의 가운데쯤


func test_probit_and_cdf_are_inverse_enough() -> void:
	for u: float in [0.05, 0.25, 0.5, 0.75, 0.95]:
		assert_float(BotPersona.cdf(BotPersona.probit(u))).is_equal_approx(u, 0.02)
	assert_float(BotPersona.halton(1, 2)).is_equal(0.5)
	assert_float(BotPersona.halton(3, 2)).is_equal(0.75)


func test_named_hands_have_no_bot12_cells() -> void:
	for h: String in ["human", "newcomer", "reader", "good", "dashsave", "dashfirst", "sloppy", "mash", "machine"]:
		var p := BotProfile.of(h)
		for k: String in ["tw", "tjit", "flick_fail", "walk_p", "mood_t", "react_tail", "relook", "potion_low"]:
			assert_bool(p.has(k)).is_false()


func test_time_sense_and_flick() -> void:
	assert_float(BotThumb.seen_left(1.0, 0.0, 2.0)).is_equal(1.0)
	assert_float(BotThumb.seen_left(1.0, 0.1, 2.0)).is_equal_approx(1.2, 0.0001)
	assert_float(BotThumb.seen_left(1.0, 0.5, -3.0)).is_equal(0.0)
	assert_bool(BotThumb.fails(0.0, 0.0)).is_false()
	assert_bool(BotThumb.fails(0.05, 0.04)).is_true()
	assert_bool(BotThumb.fails(0.05, 0.06)).is_false()


func test_mood_is_neutral_without_cause() -> void:
	assert_float(BotMood.react_mult_of(1.0, 0.0, 5.0, 100.0)).is_equal(1.0)
	assert_float(BotMood.react_mult_of(1.0, 0.02, 2.0, 100.0)).is_equal_approx(1.04, 0.0001)
	assert_float(BotMood.react_mult_of(1.0, 0.0, 0.0, 0.5)).is_equal(BotMood.HIT_REACT)
	assert_str(BotMood.atk_of("full", 0.9, 2.0)).is_equal("full")
	assert_str(BotMood.atk_of("full", 0.2, 0.0)).is_equal("full")
	assert_str(BotMood.atk_of("full", 0.2, 1.0)).is_equal("spam")
	assert_str(BotMood.atk_of("full", 0.2, -1.0)).is_equal("off")


func test_branch_hand_sticks_to_its_branch() -> void:
	BotCardPick.note_branch(null, 0)
	assert_str(String(BotCardPick.top_branch())).is_equal("")
	BotCardPick._picked = {&"reach": 1, &"speed": 2}
	assert_str(String(BotCardPick.top_branch())).is_equal("speed")
	BotCardPick.note_branch(null, 0)
	assert_int(BotCardPick._picked.size()).is_equal(0)


func test_version() -> void:
	assert_int(BotFloorSee.VER % 100).is_equal(12 if OS.get_environment("HH_BOT").trim_prefix("v13").begins_with("persona") else 11)


func test_heal_by_wave() -> void:
	var t := VsTally.new()
	t.wave = "w3"
	t._on_healed(null, 0, 5, 0, 1.0, 5)
	t._on_healed(null, 0, 7, 0, 1.0, 7)
	t.wave = "w4"
	t._on_healed(null, 0, 2, 0, 1.0, 2)
	assert_str(t.heal_line("game", "x", 0.0, 11)).contains('"w3": 12').contains('"w4": 2')


func test_heal_rows_keep_source_and_health() -> void:
	assert_array(VsHealLog.row([12.3, "boss", 9, false, 61, 100], "potion")).is_equal([12.3, "boss", 9, "potion", 61, 100])
	var h := VsHealLog.new()
	h.note(1.0, "w1", 5)  # 영웅이 없으면 적지 않는다
	assert_str(h.line("game", "x", 0.0, 11)).is_equal("[vs-heals] game x miss 0% seed 11: []")


func test_cards_frozen_from_a_wave() -> void:
	assert_bool(BotCardPick.frozen("w5", "")).is_false()
	assert_bool(BotCardPick.frozen("w4", "5")).is_false()
	assert_bool(BotCardPick.frozen("w5", "5")).is_true()
	assert_bool(BotCardPick.frozen("w6", "5")).is_true()
	assert_bool(BotCardPick.frozen("boss", "5")).is_true()
	assert_bool(BotCardPick.frozen("", "5")).is_false()
