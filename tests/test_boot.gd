extends GdUnitTestSuite
## 앱 시작 장면 (scenes/boot.tscn, scripts/game/boot.gd): 첫 틀을 바로 띄우고 본 장면은 뒤에서 읽는다 (끊김 12-05).
## 화면·소리·흐름이 예전과 같아야 한다: 같은 영상·같은 입장 곡 재생기(본 장면이 넘겨받음)·영상을 본 뒤 입장 화면부터.

const BOOT := "res://scenes/boot.tscn"
## 가볍게 읽히는 장면 (본 장면 대신: 시험에서 main.tscn 전체를 뒤에서 읽지 않게).
const LIGHT := "res://scenes/enemy.tscn"

var _opening_seen := false
var _title_seen := false
var _path := ""


func before_test() -> void:
	_path = GameSettings.settings_path
	GameSettings.settings_path = GameSettings.test_path()  # 새로 깐 앱 (영상 봄 기록이 저장되므로 빈 저장에서, 사용자 12-07)
	DirAccess.remove_absolute(GameSettings.settings_path)
	_opening_seen = GameSettings.opening_seen
	_title_seen = GameSettings.title_seen
	GameSettings.opening_seen = false
	GameSettings.title_seen = false
	MusicState.clear()


func after_test() -> void:
	DirAccess.remove_absolute(GameSettings.settings_path)
	GameSettings.settings_path = _path
	GameSettings.opening_seen = _opening_seen
	GameSettings.title_seen = _title_seen
	MusicState.clear()


func _boot(with_video: bool) -> Node:
	var b := (load(BOOT) as PackedScene).instantiate()
	b.main_scene = LIGHT
	b.change_scene = false
	b.ask_language = false  # 언어 고르기 화면은 test_language가 본다
	if not with_video:
		b.opening.stream = null
	add_child(b)
	return b


## 앱 시작 장면이 쓰는 입장 곡·소리 크기는 본 장면(Main.menu_track·Feedback.music_volume_db)과 같다 — 넘겨받을 때 곡이 바뀌거나 커지지 않게.
func test_music_matches_main_scene() -> void:
	var b := (load(BOOT) as PackedScene).instantiate()
	var main_text := FileAccess.get_file_as_string("res://scenes/main.tscn")
	assert_bool(main_text.contains('path="%s"' % b.menu_track.resource_path) and main_text.contains("menu_track = ExtResource")).is_true()
	var f := Feedback.new()
	assert_float(b.music_volume_db).is_equal(f.music_volume_db)
	f.free()
	b.free()


## 영상이 나오면 입장 곡도 같이 (트리 루트의 HanulMusic), 영상이 끝나고 본 장면이 읽히면 넘어가며 '영상 봄'을 세운다.
func test_video_then_switch_marks_opening_seen() -> void:
	var b := _boot(true)
	var seen: Array = []
	b.switched.connect(func(s: PackedScene) -> void: seen.append(s))
	await await_millis(200)
	var music: AudioStreamPlayer = b.music
	assert_object(music).is_not_null()
	assert_object(get_tree().root.get_node_or_null(^"HanulMusic")).is_same(music)
	assert_object(music.stream).is_same(b.menu_track)
	assert_bool(b.opening.is_open()).is_true()
	await await_millis(600)
	assert_array(seen).is_empty()  # 영상이 끝나기 전에는 넘어가지 않는다 (다 읽혔어도)
	b.opening.finish()  # 건너뛰기와 같은 길
	assert_bool(b.title.is_open()).is_true()  # 본 장면이 첫 틀을 그리는 동안 화면에 남는 것 = 같은 입장 화면 (검은 화면 아님)
	assert_bool(b.title.is_processing_input()).is_false()  # 누름은 본 장면의 입장 화면이 받는다
	for i in 60:
		if not seen.is_empty():
			break
		await await_millis(50)
	assert_int(seen.size()).is_equal(1)
	assert_bool(GameSettings.opening_seen).is_true()  # 본 장면은 입장 화면부터 (영상을 다시 틀지 않는다)
	b.queue_free()


## 영상이 없으면 (이미 봤거나 영상 파일 없음) 소리를 틀지 않고 읽히는 대로 넘어가며, '영상 봄'은 건드리지 않는다.
func test_no_video_switches_when_loaded() -> void:
	var b := _boot(false)
	var seen: Array = []
	b.switched.connect(func(s: PackedScene) -> void: seen.append(s))
	for i in 60:
		if not seen.is_empty():
			break
		await await_millis(50)
	assert_int(seen.size()).is_equal(1)
	assert_bool(GameSettings.opening_seen).is_false()
	b.queue_free()


## 본 장면의 Feedback은 앱 시작 장면이 틀어 둔 재생기를 넘겨받는다 (새로 만들면 입장 곡이 처음부터 다시 나온다).
func test_feedback_adopts_boot_music_player() -> void:
	var old := Feedback._music
	var p := get_tree().root.get_node_or_null(^"HanulMusic") as AudioStreamPlayer
	if p == null:  # 앞 스위트가 만든 재생기가 없으면 앱 시작 장면처럼 하나 만든다 (이름 겹침 없이)
		p = AudioStreamPlayer.new()
		p.name = "HanulMusic"
		get_tree().root.add_child(p)
	Feedback._music = null
	var f := Feedback.new()
	add_child(f)
	assert_object(Feedback._music).is_same(p)
	f.queue_free()
	Feedback._music = old if old != null and is_instance_valid(old) else p


## 본 장면이 넘겨받은 뒤 입장 곡 요청(RunMusic.menu → play_music(menu_track, 0.8))은 같은 재생기에서 그대로 이어진다 (처음부터 다시 안 나옴).
func test_menu_music_continues_after_adoption() -> void:
	var b := _boot(true)
	await await_millis(300)
	var music: AudioStreamPlayer = b.music
	var old := Feedback._music
	Feedback._music = null
	var f := Feedback.new()
	add_child(f)
	assert_object(Feedback._music).is_same(music)
	var before := music.get_playback_position()
	f.play_music(b.menu_track, 0.8)
	await await_millis(100)
	assert_bool(music.playing).is_true()
	assert_object(music.stream).is_same(b.menu_track)
	assert_float(music.get_playback_position()).is_greater_equal(before)  # 처음(0)으로 돌아가지 않음
	f.queue_free()
	b.queue_free()
	Feedback._music = old
