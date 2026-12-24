extends GdUnitTestSuite
## 새 소리 자리 (SoundSlots, 12-24): 비어 있으면 지금 소리 그대로, 고른 소리를 넣으면 그 자리만 바뀐다.

const BANK := preload("res://data/audio/sfx_bank.tres")

var heard: Array = []
var fb: Feedback


func _open(slots: Array) -> void:
	heard = []
	fb = auto_free(Feedback.new())
	var b := BANK.duplicate() as SoundBank
	b.sounds = BANK.sounds.duplicate()
	for s: StringName in _slots():
		b.sounds.erase(s)
	for s: StringName in slots:
		b.sounds[s] = BANK.sounds[&"ui"]
	fb.bank = b
	add_child(fb)
	FeedbackAudio.probe = func(kind: StringName, _g: float, _p: float, _d: float, _k: bool) -> void:
		if not String(kind).begins_with("moment:"):
			heard.append(kind)


func _slots() -> Array:
	var out := []
	for v: Variant in (SoundSlots as Script).get_script_constant_map().values():
		if v is StringName:
			out.append(v)
	out.append_array(TellShowData.get_default().element_tell.values())
	return out


func after_test() -> void:
	FeedbackAudio.probe = Callable()
	SfxFocus.reset()


func test_empty_slots_keep_the_current_sounds() -> void:
	_open([])
	for s: StringName in _slots():
		assert_bool(SoundSlots.filled(s)).override_failure_message(s).is_false()
	SkillStageFx.play_all([&"gugak_buk", &"gugak_jing"] as Array[StringName])
	BigMoment.fire(&"pilsal_ok")
	assert_array(heard).is_equal([&"gugak_buk", &"gugak_jing", &"gugak_big", &"gugak_pyeon"])
	assert_bool(SoundSlots.play_key(SoundSlots.HEARTBEAT)).is_false()


func test_filled_slot_replaces_only_its_place() -> void:
	_open([&"skill_drum", &"answer_ok", &"heartbeat"])
	SkillStageFx.play_all([&"gugak_buk", &"gugak_jing"] as Array[StringName])  # 기술 북만
	BigMoment.fire(&"pilsal_ok")
	BigMoment.fire(&"pilsal_small")  # 필살 북은 지금 북 그대로
	assert_array(heard).is_equal([&"skill_drum", &"gugak_jing", &"answer_ok", &"gugak_buk"])
	assert_bool(SoundSlots.play_key(SoundSlots.HEARTBEAT)).is_true()


func test_every_slot_is_wired() -> void:
	for w: Array in [["fx/skill_stage_fx", "SoundSlots.skill("], ["data/skill_growth_data", "SoundSlots.skill("], ["skills/finisher_bite", "SoundSlots.skill("],
			["fx/long_dash_fx", "SoundSlots.skill("], ["fx/skill_stage_fx", "DIAL_TICK"], ["combat/fuse_blast", "BLAST"], ["fx/pilsal_fire_run", "BLAST"],
			["world/hazards/powder_kegs", "BLAST"], ["fx/hero_cc_react", "SoundSlots.BIND"], ["fx/hero_cc_react", "UNBIND"], ["combat/slip_field", "FLOOR_WET"],
			["combat/slip_field", "FLOOR_SNOW"], ["ui/low_hp_vignette", "HEARTBEAT"], ["game/run_offers", "CARD_SEAL"], ["combat/tell_sound", "element_tell"]]:
		assert_bool(FileAccess.get_file_as_string("res://scripts/%s.gd" % w[0]).contains(w[1])).override_failure_message(str(w)).is_true()
	for id: StringName in [&"pilsal_ok", &"pilsal_fail", &"pilsal_hit"]:
		assert_bool(BigMomentData.get_default().entry(id).has("slot")).is_true()


## 고른 아홉은 묶음에 있고 (12-24 사용자), 들려 드리지 않은 바닥·원소는 비어 있다.
func test_chosen_nine_are_in_and_the_rest_are_not() -> void:
	for s: StringName in [&"skill_drum", &"answer_ok", &"answer_fail", &"blast", &"bind", &"unbind", &"heartbeat", &"dial_tick", &"card_seal"]:
		assert_int(BANK.variants(s).size()).override_failure_message(s).is_equal(3)
	for s: StringName in [&"floor_wet", &"floor_snow", &"tell_iron", &"tell_water", &"tell_fire", &"tell_wind"]:
		assert_bool(BANK.has(s)).override_failure_message(s).is_false()


## 쇠사슬 소리는 쇠사슬·밧줄·방패로 묶는 것에만.
func test_chain_sound_only_for_chains_and_ropes() -> void:
	for f in ["draw/hansan/chain_snare", "draw/manchuria_mid/bow_snare", "draw/myeongnyang_mid/anchor_snare", "frenzy/waki_chain_pull"]:
		assert_bool(SoundSlots.binds(load("res://data/enemies/%s.tres" % f))).override_failure_message(f).is_true()
	for f in ["draw/chochungdo/vine_grab", "draw/gwanggaeto_mid/vine_snare", "draw/gwanggaeto_mid/iron_hook", "frenzy/chochungdo_tongue_pull"]:
		assert_bool(SoundSlots.binds(load("res://data/enemies/%s.tres" % f))).override_failure_message(f).is_false()
	var a := EnemyAttackData.new()
	a.debuff = BossDebuffData.new()
	for k: String in BossDebuffData.Kind:
		a.debuff.kind = BossDebuffData.Kind[k]
		assert_bool(SoundSlots.binds(a)).override_failure_message(k).is_equal(k in ["TETHER", "DRAG", "CAGE"])


## 기술 북은 한 번에 한 겹만 (간격 0으로 세 번 불러도), 다음 타에는 다시.
func test_skill_drum_does_not_pile_up() -> void:
	_open([])
	fb.bank = BANK
	for i in 3:
		fb.play(&"skill_drum", 0.0)
	assert_int(fb._voices.kinds.count(&"skill_drum")).is_equal(1)
	fb._last_played[&"skill_drum"] = -1.0
	fb.play(&"skill_drum", 0.0)
	assert_int(fb._voices.kinds.count(&"skill_drum")).is_equal(2)


## 심장은 정예·대장 예고와 큰 순간을 비켜 주고, 너무 오래는 안 기다린다.
func test_heart_yields_to_tells() -> void:
	_open([])
	SfxFocus.reset()
	assert_bool(SfxFocus.speaking()).is_false()
	var e: Enemy = auto_free(Enemy.new())
	e.data = load("res://data/enemies/elite_warrior.tres")
	TellSound.play(e, &"e_windup")
	assert_bool(SfxFocus.speaking()).is_true()
	SfxFocus.tick(0.4)
	assert_bool(SfxFocus.speaking()).is_false()
	SfxFocus.hold(5.0, 0.3)
	assert_bool(SfxFocus.speaking()).is_true()
	var d := DeathBeatData.get_default()
	assert_bool(d.heartbeat_wait_max < HeroHpViewData.get_default().breath_period).is_true()
