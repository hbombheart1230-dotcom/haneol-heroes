extends GdUnitTestSuite
## 소리 점검 (12-24): 순간마다 소리가 불리는지, 이름이 묶음에 있는지, 떼 버스·낮춤·끝 한도·설정 크기가 이어져 있는지.

const BANK := preload("res://data/audio/sfx_bank.tres")
const MOMENTS := [&"big_beat", &"call", &"counter", &"dash", &"elite", &"frenzy", &"groggy", &"groggy_end", &"phase", &"pilsal_arm",
	&"pilsal_fail", &"pilsal_ok", &"pilsal_dodge", &"pilsal_hit", &"pilsal_block", &"pilsal_small", &"hurt_big", &"hero_down", &"ally_ready", &"ally_call"]

var heard: Array = []
var fb: Feedback


func before_test() -> void:
	heard = []
	fb = auto_free(Feedback.new())
	fb.bank = BANK
	add_child(fb)
	SfxFocus.reset()
	FeedbackAudio.probe = func(kind: StringName, _gap: float, _pitch: float, _db: float, key: bool) -> void: heard.append([kind, key])


func after_test() -> void:
	FeedbackAudio.probe = Callable()
	SfxFocus.reset()


func _names() -> Array:
	return heard.map(func(h: Array) -> StringName: return h[0])


## 코드가 부르는 소리 이름은 모두 묶음에 있다 (없는 이름은 조용히 안 난다: 화약통 폭발 e_explode가 그랬다).
func test_every_sound_named_in_code_exists() -> void:
	var re := RegEx.create_from_string("\\.play(?:_db)?\\(&\"(\\w+)\"")
	var seen := 0
	for path in _scripts("res://scripts"):
		for m in re.search_all(FileAccess.get_file_as_string(path)):
			seen += 1
			assert_bool(BANK.has(StringName(m.get_string(1)))).override_failure_message("%s: %s" % [path, m.get_string(1)]).is_true()
	assert_int(seen).is_greater(80)


func _scripts(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir + "/" + d))
	return out


## 큰 순간은 모두 자료가 있고, 음악 낮춤은 양수 (음수면 duck_music이 무시해 한 번도 안 낮아졌다).
func test_moments_have_data_and_positive_ducks() -> void:
	var d := BigMomentData.get_default()
	for id in MOMENTS:
		assert_bool(d.entry(id).is_empty()).override_failure_message(id).is_false()
	for id in d.moments:
		for k in ["duck", "focus"]:
			var v: Array = d.entry(id).get(k, [])
			if not v.is_empty():
				assert_float(float(v[0])).override_failure_message("%s %s" % [id, k]).is_greater(0.0)


func test_moment_plays_key_sounds_and_lowers_the_crowd() -> void:
	for id: StringName in [&"pilsal_arm", &"pilsal_ok", &"pilsal_hit", &"pilsal_dodge", &"pilsal_block", &"pilsal_small", &"hurt_big", &"hero_down"]:
		heard = []
		SfxFocus.reset()
		BigMoment.fire(id)
		var entry := BigMomentData.get_default().entry(id)
		var slot := StringName(entry.get("slot", &""))
		var want: Array = [[slot]] if SoundSlots.filled(slot) else entry["snd"]  # 새 소리를 끼운 자리면 그것
		for s: Array in want:
			assert_array(heard).override_failure_message("%s %s" % [id, s[0]]).contains([[StringName(s[0]), true]])
		assert_float(SfxFocus.left).override_failure_message(id).is_greater(0.0)


func test_focus_drops_fast_and_comes_back() -> void:
	SfxFocus.hold(10.0, 0.5)
	SfxFocus.tick(0.05)
	assert_float(SfxFocus.now_db).is_equal_approx(-10.0, 0.01)
	assert_float(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Crowd"))).is_equal_approx(-10.0, 0.01)
	assert_float(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"SFX"))).is_greater(-10.0)  # 설정 크기는 안 건드린다
	SfxFocus.hold(4.0, 0.1)  # 얕은 낮춤이 깊은 것을 얕게 만들지 않는다
	SfxFocus.tick(0.1)
	assert_float(SfxFocus.now_db).is_equal_approx(-10.0, 0.01)
	SfxFocus.tick(0.5)
	for i in 10:
		SfxFocus.tick(0.1)
	assert_float(SfxFocus.now_db).is_equal(0.0)


## 버스: 떼 → 효과음 → 끝(한도), 음악 → 끝. 설정의 효과음 크기가 떼 소리에도 먹는다.
func test_buses_and_settings_reach_every_sound() -> void:
	var crowd := AudioServer.get_bus_index(&"Crowd")
	assert_int(crowd).is_greater(AudioServer.get_bus_index(&"SFX"))
	assert_str(String(AudioServer.get_bus_send(crowd))).is_equal("SFX")
	assert_str(String(AudioServer.get_bus_send(AudioServer.get_bus_index(&"SFX")))).is_equal("Master")
	assert_bool(AudioServer.get_bus_effect(0, 0) is AudioEffectHardLimiter).is_true()
	fb.play(&"hit", 0.0)
	assert_str(String(_player_of(&"hit").bus)).is_equal("Crowd")
	fb.play_db(&"gugak_buk", 5.0)
	assert_str(String(_player_of(&"gugak_buk").bus)).is_equal("SFX")
	fb.play(&"hurt", 0.0)
	assert_str(String(_player_of(&"hurt").bus)).is_equal("SFX")
	for f in _scripts("res://scripts"):  # 재생기를 만드는 곳은 모두 버스를 정한다 (Master로 새면 설정이 안 먹음)
		var t := FileAccess.get_file_as_string(f)
		if t.contains("AudioStreamPlayer.new()") or t.contains("VideoStreamPlayer.new()"):
			assert_bool(t.contains(".bus = ")).override_failure_message(f).is_true()


func _player_of(kind: StringName) -> AudioStreamPlayer:
	for i in fb._players.size():
		if fb._voices.kinds[i] == kind:
			return fb._players[i]
	return null


## 작은 맞음은 맞는 소리만, 크게 맞으면 낮은 쿵까지.
func test_big_hurt_sounds_bigger() -> void:
	Feedback.player_hurt(0.05)
	assert_array(_names()).contains([&"hurt"])
	assert_array(_names()).not_contains([&"boom_sub"])
	Feedback.player_hurt(0.3)
	assert_array(_names()).contains([&"boom_sub"])


## 예고음: 졸병은 떼 소리로 작게, 대장은 크고 낮게·밀리지 않게 (소리 종류는 같다).
func test_tell_is_ranked() -> void:
	var kinds := {"waegun_soldier": TellSound.Rank.TROOP, "elite_warrior": TellSound.Rank.ELITE, "boss_general": TellSound.Rank.BOSS}
	for id: String in kinds:
		var e: Enemy = auto_free(Enemy.new())
		e.data = load("res://data/enemies/%s.tres" % id)
		assert_int(TellSound.rank(e)).override_failure_message(id).is_equal(kinds[id])
		heard = []
		TellSound.play(e, &"e_windup")
		assert_array(heard).is_equal([[&"e_windup", kinds[id] != TellSound.Rank.TROOP]])
		fb._last_played.clear()
	var boss: Enemy = auto_free(Enemy.new())
	boss.data = load("res://data/enemies/boss_general.tres")
	heard = []
	var a := EnemyAttackData.new()
	TellSound.strike(boss, a)  # 치는 소리도 대장은 떼 위로
	assert_array(heard).is_equal([[EnemyActions.sfx_for(a, false), true]])
	var d := TellShowData.get_default()
	assert_bool(d.boss_db > d.elite_db and d.elite_db > 0.0 and d.boss_pitch < d.elite_pitch).is_true()


## 변형 고름: 재 둔 수와 변형 수가 같다 (파일을 더하면 tools/audio/level_bank.py --write).
func test_trim_matches_variants() -> void:
	for k in BANK.trim_db:
		assert_int((BANK.trim_db[k] as Array).size()).override_failure_message(String(k)).is_equal(BANK.variants(k).size())
	assert_int(BANK.trim_db.size()).is_greater(20)


func test_stacked_crowd_sounds_spread() -> void:
	var v := SfxVoices.new(4)
	assert_int(v.stacked(&"hit", 1.0, 0.12)).is_equal(0)
	assert_int(v.stacked(&"hit", 1.05, 0.12)).is_equal(1)
	assert_int(v.stacked(&"hit", 1.1, 0.12)).is_equal(2)
	assert_int(v.stacked(&"hit", 1.5, 0.12)).is_equal(0)
	assert_float(FeedbackAudio.stack_pitch(0, 0.07)).is_equal(1.0)
	assert_float(FeedbackAudio.stack_pitch(1, 0.07)).is_equal_approx(0.93, 0.001)
	assert_float(FeedbackAudio.stack_pitch(2, 0.07)).is_equal_approx(1.07, 0.001)
	for n in 41:  # 오래 이어지는 떼 소리도 음높이가 한도 안 (31)
		assert_float(FeedbackAudio.stack_pitch(n, 0.07)).is_between(0.859, 1.071)


func test_menu_buttons_click() -> void:
	var s: SettingsScreen = auto_free(SettingsScreen.new())
	s.size = Vector2(720, 1280)
	assert_bool(s._on_button(s.close_rect().get_center())).is_true()
	# 설정 화면의 뗌 소리(Feedback.ui)는 settings_release.gd로 옮겨 갔다 (12-28 분할).
	for f in ["ui/settings_release", "ui/settings_button", "ui/coach_screen", "ui/credits_screen", "ui/language_pick", "ui/story_intro",
			"ui/rush_worn", "ui/tutorial_overlay", "ui/initials_carve", "ui/stage_select", "game/run_end", "game/start_flow"]:
		assert_bool(FileAccess.get_file_as_string("res://scripts/%s.gd" % f).contains("Feedback.ui")).override_failure_message(f).is_true()


## 순간 → 부르는 자리 (연출이 화면·적 장면을 필요로 해 글로 확인).
func test_moments_are_wired() -> void:
	for w: Array in [["ui/big_beat_cue_view", "pilsal_ok"], ["ui/big_beat_cue_view", "pilsal_fail"], ["fx/pilsal_result", "pilsal_hit"],
			["fx/pilsal_result", "pilsal_block"], ["fx/pilsal_result", "pilsal_dodge"], ["fx/boss_pilsal_sky", "pilsal_arm"],
			["fx/death_beat", "hero_down"], ["ui/ally_call_button", "ally_call"], ["ui/ally_call_button", "ally_ready"],
			["ui/home_summon_button", "ally_ready"], ["combat/boss_break", "groggy"], ["combat/boss_frenzy_roar", "frenzy"]]:
		assert_bool(FileAccess.get_file_as_string("res://scripts/%s.gd" % w[0]).contains("BigMoment.fire(&\"%s\")" % w[1])).override_failure_message(str(w)).is_true()


## 시전 소리는 누른 틀(skill_started)에 한 번, 끝난 때(skill_cast)엔 흔들림만 (12-24: 여섯 기술이 누르고 0.1~0.8초 조용했다).
func test_cast_sound_comes_with_the_press_and_shake_stays_at_the_end() -> void:
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		var c: SkillCaster = auto_free(SkillCaster.new())
		c.kit = (load("res://data/heroes/%s.tres" % id) as HeroData).kit
		fb.skill_caster = c
		for slot: SkillCaster.Slot in [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH, SkillCaster.Slot.COUNTER, SkillCaster.Slot.CHARGE]:
			var d := c.def_of(slot)
			var want := d.sfx if d.sfx != &"" else (&"counter" if slot == SkillCaster.Slot.COUNTER else &"slash")
			heard = []
			fb.trauma = 0.0
			fb._on_skill_started(slot, d)
			assert_array(_names()).override_failure_message("%s %d" % [id, slot]).is_equal([want])
			assert_float(fb.trauma).is_equal(0.0)
			heard = []
			fb._on_skill_cast(slot, 0)
			assert_array(_names()).override_failure_message("%s %d" % [id, slot]).not_contains([want])
			assert_bool(fb.trauma > 0.0 or d.shake_once > 0.0).override_failure_message("%s %d" % [id, slot]).is_true()
	fb.skill_caster = null


## 큰 명중 확인음 (사용자 36 "기계음 삑삑삑"): 맑은 쇠 한 음(confirm_big)이 아니라 낮은 소리로, 잇따라 나지 않게. 비우면 몸통 소리만.
## 갑옷 깨짐·휘청의 확인음은 큰 명중이 방금 났어도 그대로 난다.
func test_big_hit_confirm_is_low_and_never_chatters() -> void:
	var asked: Array = []
	FeedbackAudio.probe = func(kind: StringName, gap: float, _p: float, _db: float, _k: bool) -> void: asked.append([kind, gap])
	FeedbackAudio._hit_frame = -1
	FeedbackAudio._big_frame = -1
	FeedbackAudio.play_hit(fb, fb.feel.big_hit_damage)
	var kinds := asked.map(func(a: Array) -> StringName: return a[0])
	assert_array(kinds).contains([&"hit", &"hit_low"]).not_contains([&"confirm_big"])
	assert_float(asked[kinds.find(&"hit_low")][1]).is_greater_equal(0.3)
	for s in BANK.variants(&"confirm_big"):
		assert_bool(BANK.variants(&"hit_low").has(s)).is_false()
	assert_bool(BANK.crowd.has(&"confirm_big")).is_false()  # 이어져도 높낮이를 벌리지 않는다 ("뿅뿅")
	asked.clear()
	Feedback.poise_broken(Vector2.ZERO, true)
	Feedback.poise_broken(Vector2.ZERO, false)
	assert_int(asked.filter(func(a: Array) -> bool: return a[0] == &"confirm_big" and a[1] == 0.0).size()).is_equal(2)
	var rng := RandomNumberGenerator.new()
	for i in 20:  # 남은 확인음도 "삑"보다 낮게, 낮은 타격과 겹쳐
		assert_float(BANK.pitch_of(&"confirm_big", rng)).is_less(0.6)
	assert_float(BANK.pitch_of(&"hit", rng)).is_greater(0.9)
	fb.feel = fb.feel.duplicate()
	fb.feel.big_hit_sfx = &""
	FeedbackAudio._big_frame = -1
	asked.clear()
	FeedbackAudio.play_hit(fb, fb.feel.big_hit_damage)
	assert_bool(asked.any(func(a: Array) -> bool: return a[0] in [&"hit_low", &"confirm_big"])).is_false()


## 나오는 순간 (사용자 37 "중장들 나올때도 오락실 소리 빼줘"): 중장은 소리 없음, 대장은 낮은 북 한 번. 반격 쇳소리는 반격 때만.
func test_captains_enter_silently_and_chiefs_with_one_low_drum() -> void:
	var chiefs := 0
	var captains := 0
	for file in DirAccess.get_files_at("res://data/stages"):
		var st := load("res://data/stages/" + file.trim_suffix(".remap")) as StageTheme
		if st == null or st.waves == null:
			continue
		if st.boss:
			chiefs += 1
			var drum := _entrance(st.boss, true)
			assert_array(drum.map(func(h: Array) -> StringName: return h[0])).override_failure_message(file).is_equal([&"gugak_buk"])
			assert_float(drum[0][1]).is_less(0.8)
		for w: WaveData in st.waves.waves:
			for d: EnemyData in w.elite_group:
				if d.boss_feel == null:  # 띠가 안 뜨는 정예
					continue
				captains += 1
				assert_array(_entrance(d, false)).override_failure_message("%s %s" % [file, d.id]).is_empty()
	assert_int(chiefs).is_greater(3)
	assert_int(captains).is_greater(3)


## 나왔다고 알렸을 때 난 소리 [[이름, 음높이], ...] (진짜 신호를 거쳐).
func _entrance(d: EnemyData, chief: bool) -> Array:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	var banner: BossBanner = auto_free(BossBanner.new())
	banner.spawner = sp
	add_child(banner)
	var e: Enemy = auto_free(Enemy.new())
	e.data = d
	var got: Array = []
	FeedbackAudio.probe = func(kind: StringName, _gap: float, pitch: float, _db: float, _key: bool) -> void:
		if not String(kind).begins_with("moment:"):
			got.append([kind, pitch])
	(sp.boss_spawned if chief else sp.elite_spawned).emit(e)
	assert_str(banner._name).is_equal(d.display_name)  # 이름은 그대로 뜬다
	return got


## 방울은 어디서도 안 난다 (사용자 37): 묶음·자료·코드에 이름이 없고, 방울만 나던 순간은 소리도 떼 낮춤도 없이 예전 소리로 되돌아가지도 않는다.
func test_no_bell_anywhere() -> void:
	assert_bool(BANK.has(&"gugak_bang")).is_false()
	for dir in ["res://scripts", "res://data"]:
		for path in _files(dir):
			assert_bool(FileAccess.get_file_as_string(path).contains("gugak_bang")).override_failure_message(path).is_false()
	for id: StringName in [&"call", &"ally_ready"]:
		heard = []
		SfxFocus.reset()
		assert_bool(BigMoment.fire(id)).override_failure_message(String(id)).is_true()  # false면 부른 쪽이 예전 소리를 낸다
		assert_array(_names()).override_failure_message(String(id)).is_equal([StringName("moment:" + String(id))])
		assert_bool(SfxFocus.speaking()).override_failure_message(String(id)).is_false()
	heard = []
	BigMoment.fire(&"ally_call")
	assert_array(_names()).is_equal([&"moment:ally_call", &"gugak_buk"])
	var r: RewardFx = auto_free(RewardFx.new())
	heard = []
	r.land(Vector2.ZERO, Color.WHITE)
	r.pickup(Vector2.ZERO, Color.WHITE, "")
	assert_array(heard).is_empty()
	assert_str(String(GrassData.new().ambush_sfx)).is_empty()


func _files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") or f.ends_with(".tres"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir + "/" + d))
	return out


## 처치 밑 몸 소리는 천이 떨어지는 "퍽" 둘뿐: 높은 "짤랑"(6kHz)이 섞이지 않는다 (사용자 37). 부호 바뀜 = 높이 (퍽 1000 안팎, 짤랑 10000 이상).
func test_body_fall_has_no_high_ring() -> void:
	assert_int(BANK.variants(&"body_fall").size()).is_equal(2)
	for s: AudioStreamWAV in BANK.variants(&"body_fall"):
		var pcm := s.data
		var flips := 0
		for i in range(2, pcm.size() - 1, 2):
			if (pcm.decode_s16(i) < 0) != (pcm.decode_s16(i - 2) < 0):
				flips += 1
		assert_float(flips / s.get_length()).is_less(4000.0)
