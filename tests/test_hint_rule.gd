extends PilsalWindowRig
## 난이도마다 안내의 양 (HintRule, 사용자 12-24): 글·화살촉·필살의 답 글, 처음 보는 기술의 저장, 붉은 예고는 그대로.

const WAKI := "res://data/enemies/waegun_commander.tres"
const OSHI := "res://data/enemies/silla_relief_chief.tres"
const GALO := "res://data/enemies/boss_general.tres"
const MURONG := "res://data/enemies/yodong_murongxi.tres"

var _seen: PackedStringArray
var _path: String
var _open_all: bool


func before_test() -> void:
	super()
	_seen = GameSettings.hints_seen
	_path = GameSettings.settings_path
	_open_all = GameSettings.heroes_all_open
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	GameSettings.hints_seen = PackedStringArray()


func after_test() -> void:
	GameSettings.remove_save_files()
	GameSettings.hints_seen = _seen
	GameSettings.settings_path = _path
	GameSettings.heroes_all_open = _open_all
	super()


## 표 그대로: [난이도, 처음, 글, 필살 답 글, 0초·0.45초·0.65초의 화살촉].
func test_the_table() -> void:
	for row: Array in [
		[0, true, true, true, 1.0, 1.0, 1.0], [0, false, true, true, 1.0, 1.0, 1.0],
		[1, true, true, true, 1.0, 1.0, 1.0], [1, false, false, true, 0.0, 0.0, 1.0],
		[2, true, true, true, 1.0, 1.0, 1.0], [2, false, false, false, 0.0, 0.0, 0.0]]:
		var r := HintRule.new(row[0], row[1])
		var why := str(row)
		assert_bool(r.word()).override_failure_message(why).is_equal(row[2])
		assert_bool(r.answer()).override_failure_message(why).is_equal(row[3])
		for i in 3:
			assert_float(r.arrow([0.0, 0.45, 0.65][i])).override_failure_message(why).is_equal(row[4 + i])


## 봇이 화면 없이 묻는 길: 같은 표, 아무것도 적지 않는다.
func test_a_bot_can_ask_without_a_screen() -> void:
	var chain := "waegun_commander/TETHER"
	assert_dict(HintRule.ask(0, chain, 9, 0.0)).is_equal({"word": true, "arrow": 1.0})
	assert_dict(HintRule.ask(1, chain, 0, 0.0)).is_equal({"word": true, "arrow": 1.0})
	assert_dict(HintRule.ask(1, chain, 3, 0.35)).is_equal({"word": false, "arrow": 0.0})
	assert_dict(HintRule.ask(1, chain, 3, 0.45, 0.75)).is_equal({"word": false, "arrow": 1.0})
	assert_dict(HintRule.ask(2, chain, 0, 0.0)).is_equal({"word": true, "arrow": 1.0})
	assert_dict(HintRule.ask(2, chain, 1, 9.0)).is_equal({"word": false, "arrow": 0.0})
	var d := (load(MURONG) as EnemyData).boss_feel.frame.pilsal_answer
	var id := "yodong_murongxi/" + HintRule.answer_id(d)
	assert_bool(HintRule.ask(1, id, 5, 0.0)["word"]).is_true()
	assert_bool(HintRule.ask(2, id, 0, 0.0)["word"]).is_true()
	assert_bool(HintRule.ask(2, id, 1, 0.0)["word"]).is_false()
	assert_int(GameSettings.hints_seen.size()).is_equal(0)


func _land(path: String, mode: int) -> Enemy:
	var b := _open(load(path), false, false)
	b.difficulty_mode = mode
	player.cc_guard = CcGuard.new()
	var d: EnemyAttackData = null
	for x in b.attack.patterns:
		if x.debuff and x.debuff.kind == BossDebuffData.Kind.TETHER:
			d = x
	if d == null:
		d = BossDebuff.fit_chain(b.data.boss_feel.frenzy_skill.attack_for(mode), mode)
	b.attack.data = d
	b.attack.state = EnemyAttack.State.RECOVER
	player.global_position = b.global_position + Vector2(0, 280)
	b.attack.target_point = player.global_position
	BigBeatCueView.dismiss(b)
	assert_bool(BossDebuff.land(b, d, player)).is_true()
	return b


func _word(b: Enemy) -> String:
	var v := BigBeatCueView.of(b)
	return v.stagger_word if v else ""


func _cue() -> DashCue:
	for n in sp.get_children():
		if n is DashCue and not n.is_queued_for_deletion():
			return n
	return null


func _end(b: Enemy) -> void:
	BigBeatCueView.dismiss(b)
	BossDebuff.clear(b)
	_drop()


## 어려움의 기다림: 0.5초와 묶이는 시간의 40% 가운데 짧은 쪽 (오이당 0.75초 → 0.3초).
func test_a_short_hold_waits_less() -> void:
	var frog: BossDebuffData = (load("res://data/enemies/cc_frog.tres") as EnemyData).boss_feel.frenzy_skill.attack_for(1).debuff
	var secs := BossDebuffData.at(frog.seconds, 1)
	assert_float(secs).is_equal_approx(0.75, 0.001)
	assert_float(HintRule.new(1, false, secs).arrow(0.29)).is_equal(0.0)
	assert_float(HintRule.new(1, false, secs).arrow(0.41)).is_equal(1.0)
	assert_float(HintRule.new(1, false, 2.4).arrow(0.49)).is_equal(0.0)
	assert_float(HintRule.new(1, false, 2.4).arrow(0.61)).is_equal(1.0)
	assert_float(HintRule.new(2, false, 0.8).arrow(0.7)).is_equal(0.0)


## 진짜로 걸어 본다: 어느 난이도로든 한 번 걸리면 그 뒤로는 본 기술.
func test_the_chain_teaches_once_then_by_difficulty() -> void:
	for mode in 3:
		GameSettings.hints_seen = PackedStringArray()
		var b := _land(WAKI, mode)
		assert_str(_word(b)).is_equal("내달려 끊어라")
		assert_object(_cue()).is_not_null()
		assert_array(Array(GameSettings.hints_seen)).is_equal(["waegun_commander/TETHER"])
		_end(b)
		b = _land(WAKI, mode)
		assert_str(_word(b)).is_equal("내달려 끊어라" if mode == 0 else "")
		assert_bool(_cue() != null).is_equal(mode < 2)
		assert_object(BossDebuff.of(b)).is_not_null()  # 묶인 것은 그대로
		_end(b)


## 와키의 광폭 당기기도 같은 사슬이라 같은 말을 한다. 글이 없는 것에 걸리면 본 것으로 안 친다.
func test_a_wordless_debuff_does_not_use_up_the_first_time() -> void:
	var b := _land(WAKI, 2)
	assert_str(b.data.boss_feel.frenzy_pull.debuff.word).is_equal("내달려 끊어라")
	GameSettings.hints_seen = PackedStringArray()
	BossDebuff.say(b, BossDebuffData.new(), 1.0)
	assert_int(GameSettings.hints_seen.size()).is_equal(0)
	_end(b)


## 어려움에서 이미 본 사슬의 화살촉: 0.5초까지 안 보이다 뜨고, 그 전에 풀리면 사라지는 사이에 뜨지 않는다.
func test_the_hard_arrow_waits_and_stops_with_the_chain() -> void:
	for freed: bool in [false, true]:
		GameSettings.mark_hint_seen("waegun_commander/TETHER")
		var b := _land(WAKI, 1)
		var c := _cue()
		assert_float(c.hint.secs).is_equal_approx(1.3, 0.001)
		c._process(0.45)
		assert_float(c.hint.arrow(c._held)).is_equal(0.0)
		if freed:
			BossDebuff.clear(b)
		c._process(0.15)
		assert_float(c.hint.arrow(c._held)).is_equal_approx(0.0 if freed else 1.0, 0.01)
		_end(b)


## 바닥 디버프(물·눈보라·독풀·꿀)의 글도 같은 길 (BossDebuff.say).
func test_floor_debuffs_say_it_by_the_same_rule() -> void:
	for mode in 3:
		GameSettings.hints_seen = PackedStringArray()
		var b := _open(load(MURONG), false, false)
		b.difficulty_mode = mode
		var d := b.data.boss_feel.frenzy_skill.attack_for(mode).debuff
		assert_bool(BossDebuff.laid(d)).is_true()
		for turn in 2:
			BigBeatCueView.dismiss(b)
			BossDebuff.say(b, d, 1.0)
			assert_str(_word(b)).is_equal(d.word if mode == 0 or turn == 0 else "")
		_end(b)


## 보통에선 몇 번을 걸려도 글이 뜬다 (예전엔 판마다 두 번까지).
func test_normal_always_says_it() -> void:
	var b := _land(WAKI, 0)
	for i in 4:
		BigBeatCueView.dismiss(b)
		BossDebuff.say(b, b.attack.data.debuff, 1.0)
		assert_str(_word(b)).is_equal("내달려 끊어라")
	_end(b)


## 제 화살촉을 그리는 둘(갈로한 올가미 · 오시와케 우리)도 같은 규칙을 받는다.
func test_the_two_with_their_own_arrows_read_the_same_rule() -> void:
	for path: String in [GALO, OSHI]:
		for mode in 3:
			GameSettings.hints_seen = PackedStringArray()
			_end(_land(path, mode))
			var b := _land(path, mode)
			var v: Node2D = BossLassoView.make(b) if path == GALO else BossCageView.make(b)
			if v is BossLassoView:
				(v as BossLassoView).catch_hero(player)
			else:
				(v as BossCageView).shut(BossDebuff.of(b) as BossCage, player)
			var r: HintRule = v.get(&"hint")
			assert_int(r.mode).is_equal(mode)
			assert_bool(r.first).is_false()
			v.free()
			_end(b)


## 모용희 필살: 보통·어려움은 늘 푸는 법, 지옥은 처음 한 번만 — 남은 수는 언제나.
func test_the_pilsal_answer_text() -> void:
	for mode in 3:
		GameSettings.hints_seen = PackedStringArray()
		for turn in 2:
			var b := _open(load(MURONG), false, false)
			b.difficulty_mode = mode
			_arm(b)
			assert_bool(BossPilsalAnswer.answering(b)).is_true()
			var why := "난이도 %d, %d번째" % [mode, turn + 1]
			assert_bool(_word(b).contains("도장 곁에 가서 쳐라")).override_failure_message(why).is_equal(mode < 2 or turn == 0)
			assert_bool(_word(b).contains("남은 도장")).override_failure_message(why).is_true()
			assert_bool(HintRule.tells(b)).is_equal(mode < 2 or turn == 0)
			for w: Enemy in b.get_meta(BossPilsalAnswer.TARGETS):
				assert_bool(HintRule.tells_by(w)).override_failure_message(why).is_equal(mode < 2 or turn == 0)
			BigBeatCueView.dismiss(b)
			BossPilsalAnswer.clear(b)
			_drop()


## 안내 정도는 답 창의 길이·센 수를 안 바꾼다 (겉모습만).
func test_the_window_is_the_same_either_way() -> void:
	for mode in 3:
		var got := []
		for turn in 2:
			var b := _open(load(MURONG), false, false)
			b.difficulty_mode = mode
			_arm(b)
			got.append([snappedf(float(b.get_meta(BossPilsalAnswer.UNTIL)) - now, 0.001), int(b.get_meta(BossPilsalAnswer.HINTS))])
			BigBeatCueView.dismiss(b)
			BossPilsalAnswer.clear(b)
			_drop()
		assert_array(got[1]).is_equal(got[0])


## 붉은 예고는 처음이든 아니든, 세 난이도에서 이 규칙과 상관없이 예전 그대로.
func test_red_tells_do_not_change() -> void:
	var ts := TellShowData.get_default()
	assert_array(Array(ts.mode_by_level)).is_equal([0, 3, 1])
	for mode in 3:
		var got := []
		for seen in [[], ["waegun_commander/TETHER"]]:
			GameSettings.hints_seen = PackedStringArray(seen)
			var b := _open(load(WAKI), false, false)
			b.difficulty_mode = mode
			var row := []
			for d in b.attack.patterns:
				b.attack.data = d
				row.append(ts.floor_visible(b.attack, b.attack.tell_level))
				if d.debuff:
					assert_bool(row[-1]).override_failure_message("사슬 예고, 난이도 %d" % mode).is_true()
			got.append(row)
			_drop()
		assert_array(got[1]).is_equal(got[0])


func test_seen_ids_are_saved_and_read_back() -> void:
	GameSettings.mark_hint_seen("a/TETHER")
	GameSettings.mark_hint_seen("a/TETHER")
	assert_int(GameSettings.save_settings()).is_equal(OK)
	GameSettings.hints_seen = PackedStringArray()
	GameSettings.load_settings()
	assert_array(Array(GameSettings.hints_seen)).is_equal(["a/TETHER"])
	GameSettings.mark_hint_seen("b/PILSAL_FAR")  # 아직 안 쓴 것은 다시 읽어도 남는다
	GameSettings.load_settings()
	assert_array(Array(GameSettings.hints_seen)).contains_exactly_in_any_order(["a/TETHER", "b/PILSAL_FAR"])


## 칸이 없거나 (27.1·28의 저장) 이상한 값이거나 파일이 깨졌으면: 본 것이 없다 = 안내가 나온다. 다른 칸은 그대로 읽힌다.
func test_a_missing_or_broken_slot_shows_the_hints() -> void:
	var volume := GameSettings.sfx_volume
	GameSettings.save_settings()
	for bad: Variant in [null, 7, "글", {"a": 1}, [3, null]]:
		var cfg: ConfigFile = SafeConfig.read(GameSettings.settings_path)[0]
		cfg.set_value("game", "hints_seen", bad)  # null = 칸을 지움
		cfg.set_value("sound", "sfx_volume", 0.35)
		assert_int(SafeConfig.save(cfg, GameSettings.settings_path)).is_equal(OK)
		GameSettings.hints_seen = PackedStringArray()
		GameSettings.load_settings()
		assert_int(GameSettings.hints_seen.size()).override_failure_message(str(bad)).is_equal(0)
		assert_float(GameSettings.sfx_volume).is_equal_approx(0.35, 0.001)
	GameSettings.remove_save_files()
	var f := FileAccess.open(GameSettings.settings_path, FileAccess.WRITE)
	f.store_string("garbage [[[")
	f.close()
	GameSettings.load_settings()
	assert_int(GameSettings.hints_seen.size()).is_equal(0)
	GameSettings.sfx_volume = volume
	GameSettings.apply_audio()


## 예고 때 미리 뜨는 글 (오이당 튕기기, word_lead): 띄우기만 하고 본 것으로는 안 적는다 — 피하면 배운 것이 아니다. 한 번 맞은 뒤 지옥에서는 안 뜬다.
func test_the_early_word_is_not_counted_as_seen() -> void:
	var b := _open(load(WAKI), false, false)
	b.difficulty_mode = 2
	var d: BossDebuffData = (load("res://data/enemies/frenzy_skill/oidang.tres") as BossFrenzySkillData).attack.debuff
	assert_float(d.word_lead).is_greater(0.5)
	GameSettings.hints_seen = PackedStringArray()
	BossDebuff.warn(b, d, 1.0)
	assert_str(_word(b)).is_equal(d.word)
	assert_int(GameSettings.hints_seen.size()).is_equal(0)
	BigBeatCueView.dismiss(b)
	HintRule.meet(b, HintRule.debuff_id(d))
	BossDebuff.warn(b, d, 1.0)
	assert_str(_word(b)).is_empty()
	_drop()
