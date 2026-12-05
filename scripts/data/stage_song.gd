class_name StageSong
extends Resource
## 무대 노래 한 곡을 구간으로 나눈 것 (tools/audio/cut_song.py가 만든다).
## 전주(입장·이야기) → 1절(평소, 반복) → 후렴 → 후주(승리). 구간 넘나들기는 마디 끝에서.
## 보스 판(boss): 같은 아리랑을 국악기로 세고 빠르게 다시 만든 곡의 반복 구간 (tools/audio/cut_boss.py).
## 빠르기가 달라 마디를 기다리지 않고 바로 겹쳐 넘어간다. 없으면 보스 때 후렴.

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
## 이어 틀 다른 판 (1장: 같은 무대의 안 쓴 아리랑 판, data/songs/v05_alt_*). 있으면 평소(1절)는 이 노래 1절 → 다른 판 1절,
## 우두머리는 이 노래 우두머리 → 다른 판 우두머리를 번갈아 끝없이 잇는다 (AudioStreamPlaylist). 전주·후렴·후주는 이 노래 것.
@export var alt_take: StageSong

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
## 두 판을 잇는 클립(재생 목록)은 마디 박 수가 없어 그 구간에서 나갈 때는 마디를 기다리지 않고 바로 겹친다.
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


## 구간 하나의 클립. 1절·우두머리는 다른 판이 있으면 두 판을 잇는 반복 재생 목록.
func _clip(name: StringName) -> AudioStream:
	var tempo := boss_bpm if name == &"boss" else bpm
	var src := section_stream(name)
	var alt := alt_take.section_stream(name) if alt_take and (name == &"verse" or name == &"boss") else null
	if src == null or alt == null:
		return _timed(src, name != &"outro", tempo)
	var list := AudioStreamPlaylist.new()
	list.loop = true
	list.stream_count = 2
	list.set_list_stream(0, _chained(src, tempo))
	list.set_list_stream(1, _chained(alt, alt_take.boss_bpm if name == &"boss" else alt_take.bpm))
	return list


## 재생 목록 안의 한 판: 반복 없이 파일 끝까지 (beat_count 0 → 목록이 파일 길이로 다음 판에 넘긴다, 빈틈·잘림 없음).
## 빠르기는 남겨 둔다 (목록의 빠르기 = 첫 판 → 구간 전환 겹침 길이).
func _chained(src: AudioStream, tempo: float) -> AudioStream:
	var c := src.duplicate() as AudioStream
	if c is AudioStreamOggVorbis:
		var o := c as AudioStreamOggVorbis
		o.bpm = tempo
		o.bar_beats = bar_beats
		o.beat_count = 0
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
