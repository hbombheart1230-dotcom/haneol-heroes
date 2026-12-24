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
