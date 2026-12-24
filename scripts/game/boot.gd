extends Node
## 앱 시작 장면 (project run/main_scene): 첫 틀을 바로 띄우고 본 장면(main.tscn)은 뒤에서 읽는다.
## 예전에는 엔진이 main.tscn을 다 읽은 뒤(S20 ~4.5초, 스크립트 수백 개 준비 + 영웅·전장 자료)에야 첫 틀·오프닝 영상이 나왔다.
## 지금: 오프닝 영상과 입장 곡을 여기서 바로 틀고(같은 OpeningVideo·같은 재생기), 영상이 끝나거나 건너뛰면 본 장면으로 넘어간다
## (그동안 다 읽힘). 본 장면은 영상을 이미 본 것으로 이어 받아 입장 화면부터 — 화면·소리·흐름은 예전과 같다 (끊김 12-05).
## 가볍게 둔다: 여기서 부르는 스크립트(GameSettings·OpeningVideo·UiStyle)는 본 장면의 큰 스크립트 묶음을 끌어오지 않는다.

const MAIN_SCENE := "res://scenes/main.tscn"
## 입장 곡 재생기 이름 (FeedbackAudio.setup이 같은 이름의 재생기를 넘겨받아 곡이 끊기지 않는다).
const MUSIC_NAME := &"HanulMusic"

## 본 장면으로 넘어갈 때 (시험이 본다).
signal switched(scene: PackedScene)

@export var opening: OpeningVideo
## 영상이 끝나면 본 장면 것과 같은 입장 화면을 여기서 먼저 띄운다: 본 장면이 첫 틀을 그리는 동안(S20 1~2초) 화면에 남는 것이
## 검은 화면이 아니라 같은 입장 화면이 되게. 누름은 받지 않는다 (본 장면의 입장 화면이 이어 받음).
@export var title: TitleScreen
## 본 장면의 Main.menu_track과 같은 곡 (영상과 함께 시작해 입장 화면까지 이어진다).
@export var menu_track: AudioStream
## Feedback.music_volume_db와 같은 값 (시험이 맞춰 본다).
@export var music_volume_db: float = -14.0
## 시험용: 읽을 본 장면.
@export var main_scene: String = MAIN_SCENE
## 시험용: false면 장면을 바꾸지 않고 switched만 낸다 (시험 실행기 장면을 건드리지 않게).
@export var change_scene: bool = true
## 언어를 아직 안 골랐으면 영상 전에 고르기 화면 (LanguagePick). 시험은 끈다.
@export var ask_language: bool = true

## 입장 곡 재생기 (트리 루트, 본 장면 Feedback이 넘겨받음).
var music: AudioStreamPlayer
var _video_done := false
var _played_video := false
var _switched := false
## 입장 화면을 띄운 뒤 넘어가기까지 남은 틀 (그 틀이 화면에 나간 뒤 넘어간다).
var _title_frames := -1
var _stage_path := ""  # 뒤에서 읽는 전장 (없으면 "")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if get_tree().get_script() != null and get_tree().current_scene == self:  # 벤치·도구(자기 MainLoop)가 첫 장면으로 띄운 경우: 장면은 그쪽이 직접 만든다 — 아무것도 안 함
		set_process(false)
		return
	GameSettings.load_settings()  # 소리 크기(apply_audio)·저장 — 본 장면도 예전처럼 다시 읽는다 (같은 값)
	ResourceLoader.load_threaded_request(main_scene)
	_ask_stage()
	if ask_language and GameSettings.language == "":
		_ask_language()
		return
	_begin()


## 본 장면이 깔아 둘 전장 하나도 뒤에서 읽는다 (본 장면은 전장 이름만 물고 있다, StageShelf). 마지막에 한 전장, 없으면 첫 전장.
## 여기서는 StageShelf를 부르지 않는다: 큰 스크립트 묶음이 첫 틀 전에 딸려 온다.
func _ask_stage() -> void:
	if not change_scene or DisplayServer.get_name() == "headless":
		return
	_stage_path = "res://data/stages/%s.tres" % GameSettings.stage_id
	if GameSettings.stage_id == &"" or not ResourceLoader.exists(_stage_path):
		_stage_path = "res://data/stages/hansan_1592.tres"
	if ResourceLoader.load_threaded_request(_stage_path) != OK:
		_stage_path = ""


## 처음 켤 때 한 번: 언어를 고른 뒤 저장하고 평소 흐름으로 (영상 → 입장 화면).
func _ask_language() -> void:
	var pick := LanguagePick.new()
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	layer.add_child(pick)
	pick.open(Loc.default_for(OS.get_locale_language()))
	var code: String = await pick.picked
	GameSettings.language = code
	Loc.apply(code)
	GameSettings.save_settings()
	layer.queue_free()
	_begin()


func _begin() -> void:
	if opening and opening.stream and not GameSettings.opening_seen and not GameSettings.title_seen:
		_played_video = true
		_start_music()  # StartFlow와 같은 차례: 입장 곡 → 영상
		opening.finished.connect(_on_video_finished, CONNECT_ONE_SHOT)
		opening.open()
	else:
		_video_done = true


func _process(_delta: float) -> void:
	if _switched or not _video_done:
		return
	if _title_frames > 0:
		_title_frames -= 1
		return
	match ResourceLoader.load_threaded_get_status(main_scene):
		ResourceLoader.THREAD_LOAD_LOADED:
			if _stage_path != "" and ResourceLoader.load_threaded_get_status(_stage_path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return
			if _stage_path != "":
				get_tree().root.set_meta(&"hh_boot_stage", ResourceLoader.load_threaded_get(_stage_path))
				_stage_path = ""
			_switch(ResourceLoader.load_threaded_get(main_scene) as PackedScene)
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_switch(load(main_scene) as PackedScene)  # 뒤 읽기가 안 되면 예전처럼 그 자리에서


## 영상이 끝났거나 건너뛰었다. 본 장면이 다 읽혔으면 바로, 아니면 읽히는 대로 (그동안 boot.tscn의 검은 바탕 — 영상 바탕과 같은 색).
func _on_video_finished() -> void:
	_video_done = true
	if title:
		title.open()
		title.set_process_input(false)  # 누름은 본 장면의 입장 화면이 받는다
		_title_frames = 2


func _switch(scene: PackedScene) -> void:
	if scene == null:
		return
	_switched = true
	if _played_video:
		GameSettings.opening_seen = true  # StartFlow._on_opening_finished와 같은 뜻: 본 장면은 입장 화면부터
		GameSettings.save_settings()  # 설치 뒤 처음 한 번 (사용자 12-07): 본 장면이 설정을 다시 읽어도 그대로
	switched.emit(scene)
	if change_scene:
		get_tree().change_scene_to_packed(scene)


## FeedbackAudio.setup·start_music과 같은 재생기를 트리 루트에 만들어 입장 곡을 튼다.
func _start_music() -> void:
	if menu_track == null:
		return
	music = get_tree().root.get_node_or_null(NodePath(MUSIC_NAME)) as AudioStreamPlayer
	if music == null or music.is_queued_for_deletion():
		music = AudioStreamPlayer.new()
		music.name = MUSIC_NAME
		music.bus = &"Music"
		music.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(music)
	music.volume_db = music_volume_db
	music.stream = menu_track
	music.play.call_deferred()
