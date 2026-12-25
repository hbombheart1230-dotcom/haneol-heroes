extends PilsalWindowRig
## 필살 섞기 (PilsalMix, 12-25 사용자 "필살을 섞는 게 맞는지")와 길잡이 글 '풀 때까지만' (HintRuleData.until_solved): 구루시마만.

const KURU := "res://data/enemies/myeongnyang_kurushima.tres"
const CHAIN := "myeongnyang_kurushima/"

var _seen: PackedStringArray
var _path: String


func before_test() -> void:
	super()
	_seen = GameSettings.hints_seen
	_path = GameSettings.settings_path
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	GameSettings.hints_seen = PackedStringArray()


func after_test() -> void:
	GameSettings.remove_save_files()
	GameSettings.hints_seen = _seen
	GameSettings.settings_path = _path
	super()


func _mix() -> PilsalMixData:
	return (load(KURU) as EnemyData).boss_feel.frame.pilsal_mix


## 필살 하나를 건다 (nth번째로). 답 창이든 피하는 창이든 열린 데까지.
func _beat(nth: int, mode := 1) -> Enemy:
	var b := _open(load(KURU), false, false)
	b.difficulty_mode = mode
	b.set_meta(BossBigBeat.COUNT, nth - 1)
	_arm(b)
	return b


func test_the_order() -> void:
	for s in 40:
		assert_bool(PilsalMix.plain_at(1, s)).is_false()
		assert_bool(PilsalMix.plain_at(2, s)).is_true()
		var run := 1
		var plains := 0
		for n in range(3, 23):
			var p := PilsalMix.plain_at(n, s)
			plains += int(p)
			run = run + 1 if p == PilsalMix.plain_at(n - 1, s) else 1
			assert_int(run).override_failure_message("씨 %d, %d번째" % [s, n]).is_less(3)
		assert_int(plains).is_equal(10)
	var firsts := range(40).map(func(s: int) -> bool: return PilsalMix.plain_at(3, s))
	assert_bool(firsts.has(true) and firsts.has(false)).is_true()  # 셋째는 판마다 다르다


## '다 맞으면 50%' (사용자 12-14)는 두 필살이 같다.
func test_all_hits_are_still_half() -> void:
	var d := _mix()
	assert_float(d.plain.attack.frame_hp_frac + d.shell_frac * d.shells).is_equal_approx(0.5, 0.001)
	assert_float(d.plain.attack.recovery).is_greater_equal(d.shell_gap * (d.shells - 1) + d.shell_tell)  # 포격이 다 떨어진 뒤 지친다
	assert_float(d.shell_tell).is_greater_equal(0.9)
	assert_float(d.plain.attack.windup).is_equal((load(KURU) as EnemyData).boss_feel.big_beat.attack.windup)


func test_first_is_the_chain_second_is_the_tide() -> void:
	var b := _beat(1)
	assert_bool(PilsalMix.on(b)).is_false()
	assert_bool(_waiting(b)).is_true()
	assert_object(BossBigBeat.of(b).data).is_same(b.data.boss_feel.big_beat)
	_drop()
	b = _beat(2)
	assert_bool(PilsalMix.on(b)).is_true()
	assert_bool(b.has_meta(BossPilsalAnswer.SMALL)).is_true()
	assert_object(BossBigBeat.of(b).data).is_same(_mix().plain)
	assert_bool(b.has_meta(BossHeldPose.META)).is_true()
	assert_str(String(PilsalMix.arm_sound(b))).is_not_equal("big_beat")
	_drop()


## ㉯ 한 번을 끝까지: 물살 → 포격 세 발 → 지친 틈 (뱃전 낮음), 기꺾 아님.
func test_the_tide_runs_to_the_opening() -> void:
	var b := _beat(2)
	var shells := {}
	var opened := false
	for i in 900:
		_step(b)
		for m in sp.get_children():
			if m is BossMark and (m as BossMark)._fuse > 0.0:
				shells[m.get_instance_id()] = true
		if BossBigBeat.of(b).state == BossBigBeat.State.DOWN:
			opened = FixedGiant.of(b).is_open()
			break
	assert_int(shells.size()).is_equal(3)
	assert_bool(opened).is_true()
	assert_bool(BossBreak.broken(b)).is_false()
	_drop()


## 보통은 섞지 않는다: 둘째도 자료의 필살 그대로.
func test_normal_keeps_the_chain() -> void:
	var b := _beat(2, 0)
	assert_bool(PilsalMix.on(b)).is_false()
	assert_object(BossBigBeat.of(b).data).is_same(b.data.boss_feel.big_beat)
	_drop()


## 접힌 ㉯는 다음에도 ㉯.
func test_a_dropped_tide_comes_back() -> void:
	var b := _beat(2)
	PilsalMix.give_back(b)
	assert_int(b.get_meta(BossBigBeat.COUNT)).is_equal(1)
	assert_bool(PilsalMix.plain_at(int(b.get_meta(BossBigBeat.COUNT)) + 1, 0)).is_true()
	_drop()


## 글: 못 풀면 다음에도, 한 번 풀면 안 나온다 (보통·어려움). 지옥은 처음 한 번만 그대로.
func test_the_word_stays_until_solved() -> void:
	for mode in 3:
		for what: String in ["PILSAL_X", HintRule.DODGE]:
			GameSettings.hints_seen = PackedStringArray()
			var b := _open(load(KURU), false, false)
			b.difficulty_mode = mode
			var why := "난이도 %d %s" % [mode, what]
			assert_bool(HintRule.meet(b, what).answer()).override_failure_message(why).is_true()
			assert_bool(HintRule.meet(b, what).answer()).override_failure_message(why).is_equal(mode < 2)
			HintRule.solve(b, what)
			assert_bool(HintRule.meet(b, what).answer()).override_failure_message(why).is_false()
			_drop()


## 게임 길로: 사슬을 끊으면 그 뒤 사슬 글이 안 나오고, '피하라!'는 따로 센다.
func test_breaking_the_chain_puts_its_word_away() -> void:
	var b := _beat(1)
	assert_bool(HintRule.tells(b)).is_true()
	PilsalMix.answered(b, true)
	assert_bool(GameSettings.hints_seen.has(CHAIN + HintRule.answer_id(BossPilsalAnswer.data_of(b)) + HintRule.DONE)).is_true()
	assert_bool(GameSettings.hints_seen.has(CHAIN + HintRule.DODGE + HintRule.DONE)).is_false()
	_drop()
	b = _beat(1)
	assert_bool(HintRule.tells(b)).is_false()
	_drop()


## 다른 대장은 필살도 글도 그대로.
func test_other_bosses_do_not_change() -> void:
	for d in _bosses():
		var kuru := d.id == &"myeongnyang_kurushima"
		assert_bool(d.boss_feel.frame.pilsal_mix != null).override_failure_message(String(d.id)).is_equal(kuru)
		assert_bool(HintRule.DATA.until_solved.has(String(d.id))).override_failure_message(String(d.id)).is_equal(kuru)
