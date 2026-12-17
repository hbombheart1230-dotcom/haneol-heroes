extends GdUnitTestSuite
## 소리 묶음 '새로' (12-17 사용자 "소리도 좀 풍부하게 … 타격음 등등"): 받은 CC0 변형을 지금 변형에 더하고, 새 종류(서브 쿵·바람 오름·
## 갑옷 일어섬·몸 쓰러짐)·겹·국악 음 맞춤. '지금'이면 예전과 같다 (시험 스위치 '소리 묶음').

const BANK := "res://data/audio/sfx_bank.tres"

var bank: SoundBank
var _was: bool
var _semis: int


func before_test() -> void:
	bank = load(BANK)
	_was = bank.rich_on
	_semis = SoundBank.tune_semis


func after_test() -> void:
	bank.rich_on = _was
	SoundBank.tune_semis = _semis


func test_now_is_unchanged() -> void:
	bank.rich_on = false
	assert_array(bank.variants(&"hit")).is_equal(bank.sounds[&"hit"])
	assert_float(bank.db(&"gugak_big")).is_equal(float(bank.volume_db[&"gugak_big"]))
	assert_bool(bank.has(&"boom_sub")).is_false()
	assert_bool(bank.has(&"riser")).is_false()
	assert_array(bank.layers_of(&"gugak_kill")).is_empty()
	assert_bool(bank.keeps_pitch(&"gugak_jing")).is_false()
	var rng := RandomNumberGenerator.new()
	SoundBank.tune_semis = 3
	for i in 20:  # 국악도 예전 폭 그대로 (옮김 없음)
		var p := bank.pitch_of(&"gugak_jing", rng)
		assert_float(p).is_between(bank.pitch_range.x, bank.pitch_range.y)


func test_rich_adds_variants_and_new_kinds() -> void:
	bank.rich_on = true
	var hit := bank.variants(&"hit")
	assert_int(hit.size()).is_greater((bank.sounds[&"hit"] as Array).size())
	for s in bank.sounds[&"hit"]:
		assert_bool(hit.has(s)).is_true()  # 지금 것은 그대로 남고 더해진다
	assert_array(bank.variants(&"gugak_jing")).is_equal(bank.rich.sounds[&"gugak_jing"])  # 국악 합성은 바꿈
	assert_int(bank.variants(&"gugak_jing").size()).is_greater_equal(3)
	for k in [&"boom_sub", &"riser", &"armor_rise", &"body_fall"]:
		assert_bool(bank.has(k)).is_true()
	assert_array(bank.layers_of(&"gugak_kill")).is_not_empty()
	assert_str(String(bank.layers_of(&"gugak_kill")[0][0])).is_equal("boom_sub")
	assert_int(bank.max_of(&"gugak_jing")).is_equal(2)  # 다음 징이 앞 징 울림을 자르지 않게


## 새 종류는 모두 음량이 정해져 있고, 새 파일은 짧은 모노 (지금 효과음과 같은 형식).
func test_rich_files_are_short_mono_with_volume() -> void:
	bank.rich_on = true
	for kind: StringName in bank.rich.sounds:
		assert_bool(bank.sounds.has(kind) or bank.rich_db.has(kind)).override_failure_message(String(kind)).is_true()
		for s: AudioStream in bank.rich.sounds[kind]:
			assert_object(s).is_not_null()
			assert_float(s.get_length()).is_less_equal(1.7)
			if s is AudioStreamWAV:
				assert_bool((s as AudioStreamWAV).stereo).is_false()


## 음 있는 국악: 무작위 폭이 좁고 판 곡 조성만큼 옮겨진다.
func test_tonal_gugak_follows_song_key() -> void:
	bank.rich_on = true
	SoundBank.tune_semis = 2
	var rng := RandomNumberGenerator.new()
	var want := pow(2.0, 2.0 / 12.0)
	for i in 30:
		assert_float(bank.pitch_of(&"gugak_pyeon", rng)).is_between(want * 0.989, want * 1.011)
	assert_bool(bank.keeps_pitch(&"gugak_jing")).is_true()  # 광폭 포효가 낮게 늘이지 않음
	assert_bool(bank.keeps_pitch(&"gugak_buk")).is_false()  # 북은 지금처럼 낮게


func test_every_song_has_small_gugak_shift() -> void:
	for f in DirAccess.get_files_at("res://data/songs"):
		if not f.ends_with(".tres"):
			continue
		var s: StageSong = load("res://data/songs/" + f)
		assert_int(s.gugak_semis).is_between(-6, 5)
		assert_int(s.gugak_boss_semis).is_between(-6, 5)


func test_switch_is_registered() -> void:
	var d: TestTogglesData = load("res://data/feel/test_toggles.tres")
	var found := d.items.filter(func(it: Dictionary) -> bool: return it["id"] == &"sound_rich")
	assert_int(found.size()).is_equal(1)
	assert_str(String(found[0]["res"])).is_equal(BANK)
	assert_str(String(found[0]["prop"])).is_equal("rich_on")
	assert_bool(bool(found[0]["values"][int(found[0]["default"])])).is_true()  # 기본 = 새로
