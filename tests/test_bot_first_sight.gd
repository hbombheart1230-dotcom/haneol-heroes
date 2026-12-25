extends GdUnitTestSuite
## 손 봇 11판 (12-24): 처음 보는 수 (BotFirstSight) · 디버프에서 빠져나오기 (BotDebuffOut) · 시마즈 참았다 반격 (BotCounterHold)의 순수 시험.


class FakeTether:
	extends RefCounted
	var broken := false


class FakeSwallow:
	extends RefCounted
	func inside() -> bool:
		return true


func after_test() -> void:
	BotFirstSight.reset()


func test_first_and_second_meeting_are_worse_then_base() -> void:
	assert_float(BotFirstSight.p_of("human", 1)).is_equal(0.45)
	assert_float(BotFirstSight.p_of("human", 2)).is_equal(0.20)
	assert_float(BotFirstSight.p_of("human", 3)).is_equal(0.0)
	assert_float(BotFirstSight.p_of("reader", 1)).is_equal(0.30)
	assert_float(BotFirstSight.p_of("good", 1)).is_equal(0.15)
	assert_float(BotFirstSight.p_of("dashsave", 2)).is_equal(0.05)
	assert_float(BotFirstSight.p_of("sloppy", 1)).is_equal(0.45)  # 표에 없는 손은 사람 손 값
	assert_float(BotFirstSight.p_of("machine", 1)).is_equal(0.0)
	for hand: String in ["human", "reader", "good", "dashsave"]:
		assert_float(BotFirstSight.p_of(hand, 1)).is_greater(BotFirstSight.p_of(hand, 2))
	assert_float(BotFirstSight.p_of("human", 1)).is_greater(BotFirstSight.p_of("reader", 1))
	assert_float(BotFirstSight.p_of("reader", 1)).is_greater(BotFirstSight.p_of("good", 1))


func test_meetings_are_counted_per_move() -> void:
	BotFirstSight.reset()
	assert_int(BotFirstSight.meet("가")).is_equal(1)
	assert_int(BotFirstSight.meet("가")).is_equal(2)
	assert_int(BotFirstSight.meet("나")).is_equal(1)
	assert_int(int(BotFirstSight.c["moves"])).is_equal(2)
	BotFirstSight.reset()
	assert_int(BotFirstSight.meet("가")).is_equal(1)


## 같은 씨앗·같은 열쇠면 같은 값, 세 번째부터는 더 붙지 않는다.
func test_wrong_is_keyed_and_stops_at_the_third() -> void:
	var keep := BotHands.NAME
	BotHands.NAME = "human"
	BotRng.game_seed = 11
	var hit := 0
	for i in 400:
		BotFirstSight.reset()
		hit += 1 if BotFirstSight.wrong("수", [i]) else 0
	assert_int(hit).is_between(140, 220)  # 45%
	BotFirstSight.reset()
	var a := BotFirstSight.wrong("수", [7])
	BotFirstSight.reset()
	assert_bool(BotFirstSight.wrong("수", [7])).is_equal(a)
	BotFirstSight.meet("셋")
	BotFirstSight.meet("셋")
	for i in 50:
		assert_bool(BotFirstSight.wrong("셋", [i])).is_false()
	BotHands.NAME = keep


func test_debuff_notice_and_kind() -> void:
	assert_float(BotDebuffOut.notice(0.3, 1, 0.3)).is_equal_approx(0.6, 0.0001)
	assert_float(BotDebuffOut.notice(0.3, 2, 0.3)).is_equal_approx(0.6, 0.0001)
	assert_float(BotDebuffOut.notice(0.3, 3, 0.3)).is_equal_approx(0.3, 0.0001)
	assert_str(BotDebuffOut.kind_of(FakeTether.new())).is_equal("tether")
	assert_str(BotDebuffOut.kind_of(FakeSwallow.new())).is_equal("swallow")
	assert_str(BotDebuffOut.kind_of(RefCounted.new())).is_equal("")
	assert_str(BotDebuffOut.kind_of(null)).is_equal("")


func test_counter_only_when_the_band_is_full() -> void:
	assert_bool(BotCounterHold.full(5.0, 4.9, 1.0)).is_true()
	assert_bool(BotCounterHold.full(4.8, 4.9, 1.0)).is_false()  # 아직 차는 중
	assert_bool(BotCounterHold.full(9.0, 4.9, 0.55)).is_false()  # 페인트: 중간에 멎는 띠
	assert_bool(BotCounterHold.full(9.0, 4.9, 0.0)).is_false()  # 속았거나 서둘러 창이 없는 띠
	assert_bool(BotCounterHold.may_counter(null, 1.0)).is_true()  # 시마즈 답이 아니면 그대로
	assert_bool(BotCounterHold.hold(null, 1.0)).is_false()
	assert_vector(BotVineTrace.acorn_dir(null, null, 1.0)).is_equal(Vector2.ZERO)


func test_only_drawn_debuff_and_frenzy_moves_count() -> void:
	var e: Enemy = auto_free(Enemy.new())
	e.data = EnemyData.new()
	e.data.is_boss = true
	var plain := EnemyAttackData.new()
	var drawn := EnemyAttackData.new()
	drawn.draw_name = "뽑은 수"
	assert_bool(BotFirstSight.named(e, plain)).is_false()
	assert_bool(BotFirstSight.named(e, drawn)).is_true()
	e.data.is_boss = false
	assert_bool(BotFirstSight.named(e, drawn)).is_false()
	assert_bool(BotFirstSight.named(null, drawn)).is_false()


func test_newcomer_also_misreads_ordinary_moves_once() -> void:
	assert_bool(BotProfile.has("newcomer")).is_true()
	assert_dict(BotProfile.of("newcomer")).is_equal(BotProfile.of("human"))  # 손은 human 그대로
	assert_float(BotFirstSight.p_of("newcomer", 1)).is_equal(0.45)
	assert_float(BotFirstSight.p_of("newcomer", 2)).is_equal(0.20)
	assert_float(BotFirstSight.p_ordinary("newcomer", 1)).is_equal_approx(0.225, 0.0001)
	assert_float(BotFirstSight.p_ordinary("newcomer", 2)).is_equal(0.0)
	assert_float(BotFirstSight.p_ordinary("human", 1)).is_equal(0.0)
	assert_float(BotFirstSight.p_ordinary("good", 1)).is_equal(0.0)
	var keep := BotHands.NAME
	var e: Enemy = auto_free(Enemy.new())
	e.data = EnemyData.new()
	e.data.is_boss = true
	BotRng.game_seed = 11
	BotHands.NAME = "human"
	BotFirstSight.reset()
	for i in 60:
		assert_bool(BotFirstSight.wrong_ordinary(e, "수%d" % i, [i])).is_false()
	BotHands.NAME = "newcomer"
	var hit := 0
	for i in 400:
		hit += 1 if BotFirstSight.wrong_ordinary(e, "새 수%d" % i, [i]) else 0
	assert_int(hit).is_between(55, 125)  # 22.5%
	for i in 60:
		assert_bool(BotFirstSight.wrong_ordinary(e, "새 수0", [i])).is_false()  # 두 번째부터는 없음
	e.data.is_boss = false
	assert_bool(BotFirstSight.wrong_ordinary(e, "졸개 수", [1])).is_false()
	BotHands.NAME = keep


func test_wrong_difficulty_fails_the_game() -> void:
	assert_str(RushAp.verdict("WIN", 0, 1)).is_equal("WRONGDIFF")  # 어려움을 골랐는데 대장이 보통
	assert_str(RushAp.verdict("LOSE", 0, 1)).is_equal("WRONGDIFF")
	assert_str(RushAp.verdict("WIN", 1, 1)).is_equal("WIN")
	assert_str(RushAp.verdict("WIN", 0, 0)).is_equal("WIN")
	assert_str(RushAp.verdict("TIMEOUT", -1, 1)).is_equal("TIMEOUT")  # 대장을 못 만난 판


func test_wrong_difficulty_is_counted_without_a_boss() -> void:
	var keep := [RushAp.wrong_diff, RushAp._diff_got, RushAp.last_ran]
	RushAp.wrong_diff = 0
	RushAp._diff_got = -1  # 대장을 못 만난 판도 생성기 난이도로 잡는다
	var want := RushAp.diff_want()
	assert_str(RushAp.checked("LOSE", 1, want)).is_equal("LOSE")
	assert_int(RushAp.wrong_diff).is_equal(0)
	assert_str(RushAp.checked("LOSE", 1, want + 1)).is_equal("WRONGDIFF")
	assert_int(RushAp.wrong_diff).is_equal(1)
	assert_int(RushAp.last_ran).is_equal(want + 1)
	var id := GameSettings.difficulty_id
	GameSettings.difficulty_id = &"hrad"  # 잘못 쓴 이름은 조용히 보통이 되지 않는다
	assert_str(RushAp.checked("WIN", 1, 0)).is_equal("WRONGDIFF")
	GameSettings.difficulty_id = id
	RushAp.wrong_diff = keep[0]
	RushAp._diff_got = keep[1]
	RushAp.last_ran = keep[2]


func test_potion_picks_the_nearest_in_sight() -> void:
	assert_vector(BotPotion.nearest(Vector2.ZERO, [Vector2(300, 0), Vector2(100, 0)], 420.0)).is_equal(Vector2(100, 0))
	assert_vector(BotPotion.nearest(Vector2.ZERO, [Vector2(900, 0)], 420.0)).is_equal(Vector2.INF)
	assert_vector(BotPotion.nearest(Vector2.ZERO, [], 420.0)).is_equal(Vector2.INF)


func test_trap_stands_by_the_trap() -> void:
	assert_vector(BotTrapLure.walk_to(Vector2.ZERO, Vector2(50, 0))).is_equal(Vector2.ZERO)
	assert_vector(BotTrapLure.walk_to(Vector2.ZERO, Vector2(300, 0))).is_equal(Vector2.RIGHT)
	assert_bool(BotTrapLure.STAND < 120.0).is_true()  # 게임의 '곁'(lure 120)보다 안쪽에 선다


func test_version_is_eleven() -> void:
	assert_int(BotFloorSee.VER).is_equal(111 if BotFloorSee.ON else 11)
