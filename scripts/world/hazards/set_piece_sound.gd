class_name SetPieceSound
extends RefCounted
## 역사 장면 소리·진동 내기 (SetPieceSoundData): AllyShow가 장면 시간 u를 쓴 뒤 매 틱 tick(u)를 부른다.
## 앞 틱 u와 이번 u 사이를 지난 때의 소리·진동을 낸다 (틱이 건너뛰어도 빠뜨리지 않게, 한 번만).
## 고르는 일(due·patter_times)은 순수 — 시험은 Feedback 없이.

var d: SetPieceSoundData
var _last: float = INF
var _patter := PackedFloat32Array()
var _patter_pitch := PackedFloat32Array()
## 낸 소리·진동 수 (시험·영상 도구).
var played: int = 0
var buzzed: int = 0


func _init(data: SetPieceSoundData) -> void:
	d = data


## 예고 시작: start = 예고 시작 u (-warn_time). 그 때의 소리도 나게 조금 앞에서 센다.
func begin(start: float, rng: RandomNumberGenerator) -> void:
	_last = start - 0.001
	_patter = patter_times(d, rng)
	_patter_pitch.resize(_patter.size())
	for i in _patter.size():
		_patter_pitch[i] = rng.randf_range(d.patter_pitch.x, d.patter_pitch.y)


func tick(u: float, fb: Feedback) -> void:
	if u == INF or _last == INF:
		_last = INF
		return
	if u < _last:
		_last = u - 0.001
	for i in due(d.cue_u, _last, u):
		_play(fb, d.cue_kind[i] if i < d.cue_kind.size() else &"", d.cue_pitch[i] if i < d.cue_pitch.size() else 1.0)
	for i in due(_patter, _last, u):
		if not d.patter_kind.is_empty():
			_play(fb, d.patter_kind[i % d.patter_kind.size()], _patter_pitch[i])
	if d.peak_ms > 0 and _last < 0.0 and u >= 0.0:
		buzzed += 1
		HapticPlayer.cue(fb, &"skill", d.peak_ms, d.peak_amp)  # 기술 진동과 같은 길 (설정 끄면 안 남)
	for i in due(d.haptic_u, _last, u):
		buzzed += 1
		if fb:
			fb.haptic(d.haptic_ms, d.haptic_amp)
	_last = u


func _play(fb: Feedback, kind: StringName, pitch: float) -> void:
	if kind == &"":
		return
	played += 1
	if fb:
		fb.play(kind, 0.0, pitch)


## (prev, now] 안에 든 때들의 번호.
static func due(times: PackedFloat32Array, prev: float, now: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in times.size():
		if times[i] > prev and times[i] <= now:
			out.append(i)
	return out


## 쏟아지는 소리 때: 구간을 patter_count칸으로 나누고 칸마다 하나 (칸 안에서 흔듦).
static func patter_times(data: SetPieceSoundData, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := data.patter_count
	if n <= 0:
		return out
	var span := data.patter_to - data.patter_from
	for i in n:
		out.append(data.patter_from + span * (float(i) + rng.randf_range(0.1, 0.9)) / float(n))
	return out
