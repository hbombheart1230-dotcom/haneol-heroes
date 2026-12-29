extends GdUnitTestSuite
## 기합 소리 (VoiceData, 2026-12-02 사용자 OK): 영웅 넷 × 5·우두머리 × 3이 소리 묶음에 있고, 간격 안에서는 다시 안 내며,
## 실제 판에서만(PlayerGroundFx) 붙는다. 우두머리 예고 소리는 고른 난이도(tell_level)로 고른다.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const BOSSES := ["waegun_commander", "boss_general", "jurchen_chieftain", "cc_frog"]


func after_test() -> void:
	Feedback.instance = null


func test_every_line_is_in_the_bank() -> void:
	var bank := load("res://data/audio/sfx_bank.tres") as SoundBank
	for id in HEROES:
		var v := (load("res://data/heroes/%s.tres" % id) as HeroData).voice
		assert_object(v).override_failure_message(id).is_not_null()
		for use in [&"dash", &"finisher", &"skill"]:
			var kind := StringName(v.lines.get(use, &""))
			assert_bool(bank.has(kind)).override_failure_message("%s %s" % [id, use]).is_true()
			assert_int((bank.sounds.get(kind, []) as Array).size()).override_failure_message("%s %s 돌림" % [id, use]).is_greater_equal(2)  # 2026-12-03 젊은 기합: 쓰임당 여럿 돌림
		assert_float(float(v.gaps.get(&"dash", 0.0))).override_failure_message("%s 내닫기 간격" % id).is_between(0.8, 1.0)
		for use in [&"hurt", &"death"]:  # 2026-12-03 끔: 비명처럼 들림 (사용자)
			assert_bool(v.lines.has(use)).override_failure_message("%s %s off" % [id, use]).is_false()
		for use in v.lines:
			assert_float(bank.db(StringName(v.lines[use]))).override_failure_message("%s %s" % [id, use]).is_equal(-3.0)  # 2026-12-04 -15 → -3: 폰에서 안 들림 (맞음 소리와 비슷하게)
	for id in BOSSES:
		var v := (load("res://data/enemies/%s.tres" % id) as EnemyData).voice
		assert_object(v).override_failure_message(id).is_not_null()
		assert_bool(bank.has(StringName(v.lines.get(&"windup", &"")))).override_failure_message("%s windup" % id).is_true()
		assert_float(bank.db(&"v_boss_windup")).is_equal(-10.0)
		assert_bool(v.lines.has(&"death")).override_failure_message("%s death off" % id).is_false()  # 2026-12-03 끔: 괴물 소리 ("오크 같다", 사용자)
		# 광폭은 2026-12-04 다시 켬 (사용자 "광폭 모션이랑 함성 막 지르는거 넣어줘"): 트롤 울음 대신 사람 외침을 낮춘 함성 (FrenzyCry)
		for use in [&"frenzy", &"taunt"]:
			assert_str(String(v.lines.get(use, &""))).override_failure_message("%s %s" % [id, use]).is_not_equal("v_boss_frenzy")
			assert_bool(bank.has(StringName(v.lines.get(use, &"")))).override_failure_message("%s %s" % [id, use]).is_true()
	assert_object((load("res://data/enemies/waegun_soldier.tres") as EnemyData).voice).is_null()  # 잡몹은 조용히


func test_gaps_keep_it_from_getting_noisy() -> void:
	var f: Feedback = auto_free(Feedback.new())
	f.sfx_enabled = false
	add_child(f)
	var who: Node = auto_free(Node.new())
	add_child(who)
	var v := (load("res://data/heroes/gwanggaeto.tres") as HeroData).voice
	assert_bool(v.say(who, &"skill", f)).is_true()
	assert_bool(v.say(who, &"skill", f)).is_false()  # 같은 쓰임 간격 안
	assert_bool(v.say(who, &"dash", f)).is_false()  # 다른 쓰임도 공통 간격(any_gap) 안이면
	who.set_meta(VoiceData.META, {})
	assert_bool(v.say(who, &"dash", f)).is_true()
	assert_bool(v.say(who, &"nothing", f)).is_false()  # 없는 쓰임
	who.set_meta(VoiceData.META, {})
	assert_bool(v.say(who, &"hurt", f)).is_false()  # 끈 쓰임 (맞음)


func test_wired_only_in_the_real_run_and_by_chosen_difficulty() -> void:
	assert_bool(FileAccess.get_file_as_string("res://scripts/player/player_ground_fx.gd").contains("HeroVoice.new()")).is_true()
	var acts := FileAccess.get_file_as_string("res://scripts/combat/enemy_actions.gd")
	assert_bool(acts.contains("windup_sfx_for(e.attack.data, e.attack.tell_level)")).is_true()
	assert_bool(acts.contains("e.data.voice.say(e, &\"windup\")")).is_true()
	assert_bool(FileAccess.get_file_as_string("res://scripts/combat/boss_frenzy.gd").contains("e.data.voice.say(e, &\"frenzy\")")).is_true()
	assert_bool(FileAccess.get_file_as_string("res://scripts/combat/enemy_death.gd").contains("e.data.voice.say(e, &\"death\")")).is_true()
