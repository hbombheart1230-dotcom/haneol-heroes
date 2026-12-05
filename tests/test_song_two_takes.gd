extends GdUnitTestSuite
## 1장 무대 노래: 평소(1절)·우두머리는 첫 판과 다른 판(v05_alt_*)을 번갈아 잇는다 (2026-12-07 사용자 결정).

const CH1 := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]


func test_ch1_verse_and_boss_chain_both_takes() -> void:
	for id in CH1:
		var song := load("res://data/songs/%s.tres" % id) as StageSong
		assert_object(song.alt_take).is_not_null()
		var s := song.interactive()
		for sec in [&"verse", &"boss"]:
			var list := s.get_clip_stream(StageSong.SECTIONS.find(sec)) as AudioStreamPlaylist
			assert_object(list).is_not_null()
			assert_bool(list.loop).is_true()
			assert_int(list.stream_count).is_equal(2)
			var a := list.get_list_stream(0) as AudioStreamOggVorbis
			var b := list.get_list_stream(1) as AudioStreamOggVorbis
			assert_str(a.resource_path).is_empty()  # 사본: 원본 파일 리소스는 그대로
			assert_bool(a.loop or b.loop).is_false()
			assert_int(a.beat_count + b.beat_count).is_equal(0)  # 파일 길이로 넘긴다
			assert_float(list.get_length()).is_equal_approx(
				song.section_stream(sec).get_length() + song.alt_take.section_stream(sec).get_length(), 0.01)
		# 전주·후렴·후주는 첫 판 하나
		for sec in [&"intro", &"chorus", &"outro"]:
			assert_bool(s.get_clip_stream(StageSong.SECTIONS.find(sec)) is AudioStreamOggVorbis).is_true()
		assert_bool((song.verse as AudioStreamOggVorbis).loop).is_false()


func test_song_without_alt_take_keeps_single_loop() -> void:
	var song := load("res://data/songs/v05_noryang_1598.tres") as StageSong
	assert_object(song.alt_take).is_null()
	var verse := song.interactive().get_clip_stream(1) as AudioStreamOggVorbis
	assert_object(verse).is_not_null()
	assert_bool(verse.loop).is_true()


## 첫 판 끝을 지나 섞으면 다른 판 소리가 이어진다 (빈틈 없음), 둘째 판 끝에서 다시 첫 판으로.
func test_playlist_moves_on_to_other_take_without_gap() -> void:
	var song := load("res://data/songs/hansan_1592.tres") as StageSong
	var list := song.interactive().get_clip_stream(1) as AudioStreamPlaylist
	var len_a := list.get_list_stream(0).get_length()
	var rate := AudioServer.get_mix_rate()
	var pb := list.instantiate_playback()
	pb.start(len_a - 0.25)
	var buf := pb.mix_audio(1.0, int(rate * 0.5))
	assert_float(_peak(buf, int(rate * 0.3), int(rate * 0.5))).is_greater(0.01)
	assert_bool(pb.is_playing()).is_true()
	var pb2 := list.instantiate_playback()
	pb2.start(list.get_length() - 0.25)
	var buf2 := pb2.mix_audio(1.0, int(rate * 0.5))
	assert_float(_peak(buf2, int(rate * 0.3), int(rate * 0.5))).is_greater(0.01)
	assert_bool(pb2.is_playing()).is_true()


func _peak(buf: PackedVector2Array, from: int, to: int) -> float:
	var m := 0.0
	for i in range(from, mini(to, buf.size())):
		m = maxf(m, maxf(absf(buf[i].x), absf(buf[i].y)))
	return m
