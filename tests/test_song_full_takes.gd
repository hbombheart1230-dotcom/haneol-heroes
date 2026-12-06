extends GdUnitTestSuite
## 전장 노래는 곡 전체를 끝까지 틀고 다음 곡으로 겹쳐 넘긴다 (사용자 규칙 2026-12-07). 1·2장은 두 판을 번갈아, 3장은 한 곡 반복.

const CH1 := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo",
	"v05_myeongnyang", "v05_yodong", "v05_tsushima", "v05_chochungdo2"]  # 1·2장: 두 판 번갈아
const ONE_BOSS := ["v05_myeongnyang"]  # 우두머리는 한 판만 반복 (사용자 12-07 '가': 명량 B판 0:51 뺌)
const ONE_SONG := ["v05_noryang_1598", "v05_silla_rescue", "v05_sagun6jin", "v05_mukpodo"]


func test_ch1_ch2_alternate_two_whole_songs() -> void:
	for id in CH1:
		var song := load("res://data/songs/%s.tres" % id) as StageSong
		assert_int(song.stage_takes.size()).is_equal(2)
		assert_int(song.boss_takes.size()).is_equal(1 if id in ONE_BOSS else 2)
		var s := song.interactive()
		for sec in [&"verse", &"boss"]:
			var takes: Array[AudioStream] = song.stage_takes if sec == &"verse" else song.boss_takes
			var list := s.get_clip_stream(StageSong.SECTIONS.find(sec)) as AudioStreamPlaylist
			assert_object(list).is_not_null()
			assert_bool(list.loop).is_true()
			assert_int(list.stream_count).is_equal(2)
			assert_float(list.fade_time).is_equal(song.take_fade)
			for i in 2:
				var o := list.get_list_stream(i) as AudioStreamOggVorbis
				assert_str(o.resource_path).is_empty()  # 사본: 원본 파일 리소스는 그대로
				assert_bool(o.loop).is_false()
				assert_float(takes[i % takes.size()].get_length()).is_greater(60.0)  # 곡 전체 (대마도 우두머리 A 69초가 가장 짧다)
				# 넘기는 때: 곡 끝에서 take_fade초 앞, 한 박 안쪽
				var switch_at := o.beat_count * 60.0 / o.bpm
				assert_float(o.get_length() - switch_at).is_between(song.take_fade, song.take_fade + 60.0 / o.bpm)
		if song.intro:  # 1장: 전주·후주는 구간 그대로 (2장 새 곡엔 없음)
			for sec in [&"intro", &"outro"]:
				assert_bool(s.get_clip_stream(StageSong.SECTIONS.find(sec)) is AudioStreamOggVorbis).is_true()
		assert_object(s.get_clip_stream(2)).is_null()  # 후렴 구간 파일은 정리됨 (보스는 곡 전체)
		assert_str(String(RunMusic.section_for(&"boss", song))).is_equal("boss")


func test_one_song_stages_repeat_that_whole_song() -> void:
	for id in ONE_SONG:
		var song := load("res://data/songs/%s.tres" % id) as StageSong
		assert_int(song.stage_takes.size()).is_equal(1)
		assert_int(song.boss_takes.size()).is_equal(1)
		for pair in [[1, song.stage_takes[0]], [4, song.boss_takes[0]]]:
			var list := song.interactive().get_clip_stream(pair[0]) as AudioStreamPlaylist
			assert_int(list.stream_count).is_equal(2)  # 같은 곡 두 칸: 끝 → 처음도 겹친다
			assert_float(list.fade_time).is_greater(0.5)
			assert_str(list.get_list_stream(0).resource_path).is_empty()
			assert_float(list.get_list_stream(1).get_length()).is_equal_approx((pair[1] as AudioStream).get_length(), 0.01)


func test_song_without_takes_keeps_section_loop() -> void:
	var song := StageSong.new()
	song.verse = (load("res://data/songs/hansan_1592.tres") as StageSong).intro
	var verse := song.interactive().get_clip_stream(1) as AudioStreamOggVorbis
	assert_object(verse).is_not_null()
	assert_bool(verse.loop).is_true()


## 첫 곡 끝을 지나 섞으면 다음 곡이 이어 나온다 (빈틈 없음), 마지막 곡 끝에서 다시 첫 곡으로.
func test_playlist_moves_on_to_next_song_without_gap() -> void:
	var song := load("res://data/songs/hansan_1592.tres") as StageSong
	var list := song.interactive().get_clip_stream(1) as AudioStreamPlaylist
	var rate := AudioServer.get_mix_rate()
	for from in [list.get_list_stream(0).get_length() - 2.5, list.get_length() - 2.5]:
		var pb := list.instantiate_playback()
		pb.start(from)
		var buf := pb.mix_audio(1.0, int(rate * 4.0))
		assert_bool(pb.is_playing()).is_true()
		# 1초 단위로 어디에도 소리가 끊긴 데가 없다
		for k in 4:
			assert_float(_peak(buf, int(rate * k), int(rate * (k + 1)))).is_greater(0.005)


func _peak(buf: PackedVector2Array, from: int, to: int) -> float:
	var m := 0.0
	for i in range(from, mini(to, buf.size())):
		m = maxf(m, maxf(absf(buf[i].x), absf(buf[i].y)))
	return m
