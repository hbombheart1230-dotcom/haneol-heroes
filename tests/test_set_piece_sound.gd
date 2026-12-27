extends GdUnitTestSuite
## 역사 장면 소리·진동 박자 (12-16 "소리도 없고 썰렁하네 순식간이고"): 열두 장면 모두 조짐 → 휙 → 쏟아지는 꽂힘 → 정점 → 여운,
## 저장소 효과음 묶음에 있는 이름만, 화살 비(요동·4군)는 물결로 1.2초 넘게 꽂힘.

const BANK := "res://data/audio/sfx_bank.tres"


func _all() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at("res://data/stages/setpieces"):
		if f.ends_with(".tres"):
			out.append(f.get_basename())
	return out


func _ev(n: String) -> BattleEventData:
	return load("res://data/stages/setpieces/%s.tres" % n) as BattleEventData


func test_due_picks_each_time_once() -> void:
	var t := PackedFloat32Array([-1.0, -0.5, 0.0, 0.4])
	assert_array(Array(SetPieceSound.due(t, -1.2, -0.5))).is_equal([0, 1])
	assert_array(Array(SetPieceSound.due(t, -0.5, 0.0))).is_equal([2])
	assert_array(Array(SetPieceSound.due(t, 0.0, 0.3))).is_empty()


func test_patter_spreads_over_its_window() -> void:
	var d := SetPieceSoundData.new()
	d.patter_count = 10
	d.patter_from = -1.5
	d.patter_to = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var t := SetPieceSound.patter_times(d, rng)
	assert_int(t.size()).is_equal(10)
	for i in t.size():
		assert_float(t[i]).is_between(-1.5 + 0.15 * i, -1.5 + 0.15 * (i + 1))


func test_every_set_piece_has_layered_sound_from_the_bank() -> void:
	var bank := load(BANK) as SoundBank
	assert_int(_all().size()).is_equal(12)
	for n: String in _all():
		var e := _ev(n)
		var s := e.show.sound
		assert_object(s).override_failure_message("%s: 소리 박자 없음" % n).is_not_null()
		assert_int(s.cue_kind.size()).override_failure_message(n).is_equal(s.cue_u.size())
		assert_int(s.cue_pitch.size()).override_failure_message(n).is_equal(s.cue_u.size())
		for k: StringName in s.cue_kind + s.patter_kind:
			assert_bool(bank.has(k)).override_failure_message("%s: 묶음에 없는 소리 %s" % [n, k]).is_true()
		var before := 0
		var after := 0
		for u in s.cue_u:
			assert_float(u).override_failure_message("%s: 예고 앞 소리" % n).is_greater_equal(-e.warn_time - 0.001)
			before += int(u < 0.0)
			after += int(u > 0.0)
		assert_int(before).override_failure_message("%s: 조짐·휙 없음" % n).is_greater_equal(2)
		assert_int(after).override_failure_message("%s: 여운 없음" % n).is_greater_equal(1)
		assert_int(s.patter_count).override_failure_message("%s: 쏟아지는 소리 없음" % n).is_greater_equal(10)
		assert_int(s.peak_ms).override_failure_message("%s: 정점 진동 없음" % n).is_greater(0)


func test_sound_plays_every_cue_once_through_a_piece() -> void:
	var s := _ev("yodong_sukgun").show.sound
	var snd := SetPieceSound.new(s)
	var rng := RandomNumberGenerator.new()
	snd.begin(-2.6, rng)
	var u := -2.6
	while u < 1.5:
		snd.tick(u, null)
		u += 1.0 / 60.0
	assert_int(snd.played).is_equal(s.cue_u.size() + s.patter_count)
	assert_int(snd.buzzed).is_equal(1 + s.haptic_u.size())


func test_arrow_rain_lands_in_waves_inside_the_warning() -> void:
	for n: String in ["four_garrisons_pajeo"]:  # 요동은 새 화살 비(33)라 물결 방식이 아님
		var e := _ev(n)
		var d := e.show
		assert_bool(d.rain_waves).override_failure_message(n).is_true()
		assert_float(d.act.first_time).override_failure_message("%s: 물결 길이" % n).is_between(1.2, 1.5)
		assert_float(d.act.first_u + d.act.first_time).override_failure_message(n).is_less_equal(0.0)
		# 가장 이른 물결의 화살도 예고가 시작된 뒤에 떠남 (조짐 북이 먼저)
		assert_float(-d.act.first_u + d.fly_time + d.shot_stagger).override_failure_message(n).is_less(e.warn_time - 0.1)
		assert_float(d.stuck_time).override_failure_message("%s: 앞 물결 화살이 정점까지 꽂혀 있게" % n).is_greater(-d.act.first_u)
