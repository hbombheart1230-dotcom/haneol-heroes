class_name StageSong
extends Resource
## 무대 노래: 평소·우두머리는 곡 전체 목록(stage_takes·boss_takes, 아래)을 끝까지 이어 틀고, 전주·후주는 구간 파일 (있는 곳만).
## 옛 방식: 구간(1절·후렴·우두머리 반복, tools/audio/cut_song.py·cut_boss.py) — 곡 전체 목록이 없을 때만 쓰고, 지금 데이터엔 없다.
## 우두머리로는 마디를 기다리지 않고 바로 겹쳐 넘어간다 (boss_fade). 우두머리 곡이 하나도 없으면 후렴 구간.

const SECTIONS: Array[StringName] = [&"intro", &"verse", &"chorus", &"outro", &"boss"]

@export var intro: AudioStream
@export var verse: AudioStream
@export var chorus: AudioStream
@export var outro: AudioStream
@export var boss: AudioStream
## 노랫소리 끔용 반주 (판 중에만): 원곡에서 목소리 없는 구간을 이어 붙인 반복 곡 (tools/audio/make_vocal_off.py).
## 짧은 곡은 같은 이름으로 파일만 갈아 끼우면 된다. 없으면 노랫소리를 꺼도 원곡이 나온다.
@export var instrumental_stage: AudioStream
@export var instrumental_boss: AudioStream
## 보스 판의 빠르기 (본곡과 다르다).
@export var boss_bpm: float = 120.0
## 보스 판으로 겹쳐 넘어가는 시간(초).
@export var boss_fade: float = 0.8
## 빠르기와 한 마디의 박 수 (마디 끝 전환에 쓴다). 국악 12/8 장단이면 bar_beats = 4 (점4분 기준).
@export var bpm: float = 100.0
@export var bar_beats: int = 4
## 구간이 바뀔 때 겹쳐 넘어가는 박 수.
@export var fade_beats: float = 1.0
## 곡 전체로 이어 틀기 (사용자 규칙 2026-12-07: "OST는 그냥 다 전체 노래 틀어서 이어 끝까지, 자연스럽게 이어 붙이고").
## 있으면 평소(1절)·우두머리 자리에 구간 대신 이 곡들을 처음부터 끝까지 차례로 틀고, 마지막 곡 뒤엔 첫 곡으로 (끝없이).
## 곡 끝에서 다음 곡으로 take_fade초 겹친다 (AudioStreamPlaylist). 한 곡뿐이면 그 곡 전체를 반복 (끝 → 처음도 겹쳐서). 파일은 tools/audio/prepare_full_songs.py.
@export var stage_takes: Array[AudioStream] = []
@export var boss_takes: Array[AudioStream] = []
@export var take_fade: float = 1.5
## 국악(징·편경·가야금, G 오음 바탕)을 이 곡 조성에 맞춰 옮길 반음 (평소·우두머리). 소리 묶음 '새로'일 때만 (SoundBank.tune_semis).
## tools/audio/song_keys.py가 곡 전체(stage_takes·boss_takes 첫 곡)의 조성을 재서 쓴다 (단조는 나란한조 장조 으뜸음으로).
@export var gugak_semis: int = 0
@export var gugak_boss_semis: int = 0
## 곡 전체 목록이 있으면 1절·후렴·우두머리 구간 파일은 두지 않는다 (안 들려서 2026-12-07 정리, 전주·후주·반주만 남김).

var _built: AudioStreamInteractive
var _loops: Dictionary = {}


## 노랫소리 끔용 반복 곡 (boss면 우두머리용). 없으면 null. 원본 리소스는 건드리지 않고 반복만 켠 사본.
func vocal_off_stream(boss_part: bool) -> AudioStream:
	var src: AudioStream = instrumental_boss if boss_part else instrumental_stage
	if src == null:
		return null
	if not _loops.has(boss_part):
		var c := src.duplicate() as AudioStream
		if c is AudioStreamOggVorbis:
			(c as AudioStreamOggVorbis).loop = true
		_loops[boss_part] = c
	return _loops[boss_part]


func section_stream(name: StringName) -> AudioStream:
	return {&"intro": intro, &"verse": verse, &"chorus": chorus, &"outro": outro, &"boss": boss}.get(name)


## 구간 넘나드는 스트림 (한 번 만들어 재사용). 1절·후렴·전주는 반복, 후주는 한 번.
## 곡 전체를 잇는 클립(재생 목록)은 마디 박 수가 없어 그 구간에서 나갈 때는 마디를 기다리지 않고 바로 겹친다.
func interactive() -> AudioStreamInteractive:
	if _built:
		return _built
	var s := AudioStreamInteractive.new()
	s.clip_count = SECTIONS.size()
	for i in SECTIONS.size():
		s.set_clip_name(i, SECTIONS[i])
		s.set_clip_stream(i, _clip(SECTIONS[i]))
	s.initial_clip = 1
	# 어디서든 → 후렴·후주·1절: 다음 마디 끝에서 겹쳐 넘어간다 (보스 등장·승리·다시 시작).
	for to in [1, 2, 3]:
		s.add_transition(AudioStreamInteractive.CLIP_ANY, to, AudioStreamInteractive.TRANSITION_FROM_TIME_NEXT_BAR,
			AudioStreamInteractive.TRANSITION_TO_TIME_START, AudioStreamInteractive.FADE_CROSS, fade_beats)
	# 보스 판으로는 바로 겹쳐서 (빠르기가 달라 마디를 맞출 수 없다). 겹치는 박 수는 boss_fade초를 본곡 박으로.
	s.add_transition(AudioStreamInteractive.CLIP_ANY, 4, AudioStreamInteractive.TRANSITION_FROM_TIME_IMMEDIATE,
		AudioStreamInteractive.TRANSITION_TO_TIME_START, AudioStreamInteractive.FADE_CROSS, boss_fade * bpm / 60.0)
	# 전주로는 바로 (패배·메뉴): 박자를 기다리지 않는다.
	s.add_transition(AudioStreamInteractive.CLIP_ANY, 0, AudioStreamInteractive.TRANSITION_FROM_TIME_IMMEDIATE,
		AudioStreamInteractive.TRANSITION_TO_TIME_START, AudioStreamInteractive.FADE_CROSS, fade_beats)
	_built = s
	return s


## 구간 하나의 클립. 1절·우두머리는 곡 전체 목록이 있으면 그것 (구간 파일 대신).
func _clip(name: StringName) -> AudioStream:
	var tempo := boss_bpm if name == &"boss" else bpm
	var takes: Array[AudioStream] = []
	for t in (stage_takes if name == &"verse" else boss_takes if name == &"boss" else []):
		if t:
			takes.append(t)
	if takes.is_empty():
		return _timed(section_stream(name), name != &"outro", tempo)
	if takes.size() == 1:  # 한 곡: 같은 곡을 두 칸에 넣어 끝 → 처음도 겹쳐 넘긴다
		takes.append(takes[0])
	var list := AudioStreamPlaylist.new()
	list.loop = true
	list.fade_time = take_fade
	list.stream_count = takes.size()
	for i in takes.size():
		list.set_list_stream(i, _chained(takes[i], tempo))
	return list


## 재생 목록 안의 한 곡: 반복 없이 끝까지. 끝 take_fade초 앞에서 다음 곡이 시작되고 이 곡 꼬리는 take_fade초에 걸쳐 줄어든다.
## 목록은 박 수(beat_count)로 넘길 때를 재므로, 빠르기는 자로만 쓴다 (곡의 실제 빠르기와 달라도 넘기는 때만 1박 안쪽으로 달라진다).
func _chained(src: AudioStream, tempo: float) -> AudioStream:
	var c := src.duplicate() as AudioStream
	if c is AudioStreamOggVorbis:
		var o := c as AudioStreamOggVorbis
		o.bpm = tempo
		o.bar_beats = bar_beats
		o.beat_count = maxi(1, int(floor((o.get_length() - take_fade) * tempo / 60.0)))
		o.loop = false
	return c


## 박자 정보를 단 사본 (원본 파일 리소스는 건드리지 않는다).
func _timed(src: AudioStream, loop: bool, tempo: float) -> AudioStream:
	if src == null:
		return null
	var c := src.duplicate() as AudioStream
	if c is AudioStreamOggVorbis:
		var o := c as AudioStreamOggVorbis
		o.bpm = tempo
		o.bar_beats = bar_beats
		o.beat_count = int(round(o.get_length() * tempo / 60.0))
		o.loop = loop
	return c
