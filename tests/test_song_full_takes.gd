extends GdUnitTestSuite
## 전장 노래는 곡 전체를 끝까지 틀고 처음으로 겹쳐 넘겨 반복한다 (사용자 규칙 2026-12-07).
## 사용자 12-07: 전장마다 평소·우두머리 한 판씩만 (B판 뺌), 음질 Vorbis 96kbps.

const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo",
	"v05_myeongnyang", "v05_yodong", "v05_tsushima", "v05_chochungdo2",
	"v05_noryang_1598", "v05_silla_rescue", "v05_sagun6jin", "v05_mukpodo"]
const MUSIC_DIR := "res://assets/audio/music"
const MAX_KBPS := 110.0  # 96kbps VBR (실제 약 90): 128kbps로 되돌아가면 걸린다


func test_every_stage_repeats_one_whole_song() -> void:
	for id in STAGES:
		var song := load("res://data/songs/%s.tres" % id) as StageSong
		assert_int(song.stage_takes.size()).is_equal(1)
		assert_int(song.boss_takes.size()).is_equal(1)
		var s := song.interactive()
		for sec in [&"verse", &"boss"]:
			var take: AudioStream = song.stage_takes[0] if sec == &"verse" else song.boss_takes[0]
			var list := s.get_clip_stream(StageSong.SECTIONS.find(sec)) as AudioStreamPlaylist
			assert_object(list).is_not_null()
			assert_bool(list.loop).is_true()
			assert_int(list.stream_count).is_equal(2)  # 같은 곡 두 칸: 끝 → 처음도 겹친다
			assert_float(list.fade_time).is_equal(song.take_fade)
			assert_float(take.get_length()).is_greater(60.0)  # 곡 전체 (대마도 우두머리 69초가 가장 짧다)
			for i in 2:
				var o := list.get_list_stream(i) as AudioStreamOggVorbis
				assert_str(o.resource_path).is_empty()  # 사본: 원본 파일 리소스는 그대로
				assert_bool(o.loop).is_false()
				assert_float(o.get_length()).is_equal_approx(take.get_length(), 0.01)
				# 넘기는 때: 곡 끝에서 take_fade초 앞, 한 박 안쪽
				var switch_at := o.beat_count * 60.0 / o.bpm
				assert_float(o.get_length() - switch_at).is_between(song.take_fade, song.take_fade + 60.0 / o.bpm)
		if song.intro:  # 1·3장: 전주·후주는 구간 그대로 (2장 새 곡엔 없음)
			for sec in [&"intro", &"outro"]:
				assert_bool(s.get_clip_stream(StageSong.SECTIONS.find(sec)) is AudioStreamOggVorbis).is_true()
		assert_object(s.get_clip_stream(2)).is_null()  # 후렴 구간 파일은 정리됨 (보스는 곡 전체)
		assert_str(String(RunMusic.section_for(&"boss", song))).is_equal("boss")


## B판 파일은 남지 않는다 (내보내기에서도 빠짐), 남은 음악은 모두 96kbps 언저리.
func test_music_files_are_one_take_at_96k() -> void:
	var files := _oggs(MUSIC_DIR)
	assert_int(files.size()).is_greater(40)
	for path in files:
		assert_bool(path.get_file().get_basename().ends_with("_b")).override_failure_message(path).is_false()
		var stream := load(path) as AudioStreamOggVorbis
		var kbps := FileAccess.open(path, FileAccess.READ).get_length() * 8.0 / stream.get_length() / 1000.0
		assert_float(kbps).override_failure_message("%s %.0fkbps" % [path, kbps]).is_less(MAX_KBPS)


func _oggs(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for d in DirAccess.get_directories_at(dir):
		if d != "common":  # 내보내기에서 빠지는 옛 임시 곡
			out.append_array(_oggs(dir.path_join(d)))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".ogg"):
			out.append(dir.path_join(f))
	return out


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
