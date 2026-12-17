class_name SoundBank
extends Resource
## 효과음 묶음: 종류 이름 → 여러 변형 (재생할 때 하나를 무작위로). 없는 종류는 Feedback이 합성음으로 대신한다.
## 소리 파일은 tools/audio/prepare_audio.py가 CC0 원본에서 만든다.

## { &"slash": [AudioStream, ...], ... }
@export var sounds: Dictionary = {}
## 종류별 음량 보정(dB). 없으면 0.
@export var volume_db: Dictionary = {}
## 종류별 우선순위 (클수록 중요, 없으면 1). 재생기가 모자라면 낮은 것부터 끊는다 (SfxVoices).
@export var priority: Dictionary = {}
## 종류별 동시에 울릴 수 있는 최대 수 (없거나 0이면 제한 없음).
@export var max_voices: Dictionary = {}
## 한 프레임에 새로 시작하는 소리 상한 (SfxVoices.admit, 죽음·몰이 프레임에 겹쳐 터지는 것). 0 = 제한 없음.
## 같은 종류 / 겹 소리 합 / 우선순위가 이 값 이상이면 상한과 상관없이 내고 세지도 않는다 (예고·처치·피격·목소리).
@export var frame_max_same: int = 2
@export var frame_max_total: int = 5
@export var frame_keep_prio: int = 2
## 피치 무작위 범위 (배율). 같은 소리 반복이 덜 거슬리게.
@export var pitch_range: Vector2 = Vector2(0.94, 1.06)

@export_group("소리 묶음 '새로' (12-17 사용자 '소리도 좀 풍부하게', 시험 스위치 '소리 묶음')")
## 켜면 rich 묶음의 변형을 지금 변형에 더하고(rich_replace 종류는 바꿈), 새 종류(서브 쿵·바람 오름·갑옷 일어섬·몸 쓰러짐)를 낸다.
## 끄면 예전 그대로 (rich를 보지 않음).
@export var rich_on: bool = false
@export var rich: SoundBank
## 지금 변형을 버리고 rich 것만 쓰는 종류 (국악 합성 변형을 새로 만든 것).
@export var rich_replace: Array[StringName] = []
## 켰을 때만 쓰는 음량·우선순위·동시 수 (새 종류 + 바꾸는 값). 없으면 지금 값.
@export var rich_db: Dictionary = {}
@export var rich_prio: Dictionary = {}
@export var rich_max: Dictionary = {}
## 켰을 때 같이 내는 겹: 종류 → [[겹 종류, 음높이 배율], ...] (북 처치 밑 서브 쿵, 쓰러짐 밑 몸 소리).
@export var rich_layers: Dictionary = {}
## 음높이 있는 국악 (징·편경·가야금): 켰을 때 무작위 폭을 좁히고(tonal_range) 판 곡 조성에 맞춰 옮긴다 (tune_semis 반음).
@export var tonal: Array[StringName] = []
@export var tonal_range: Vector2 = Vector2(0.99, 1.01)

## 지금 판 곡에 맞춘 국악 옮김 (반음, RunMusic.cue가 StageSong.gugak_semis로 정함). 소리 묶음 '새로'일 때만 쓴다.
static var tune_semis: int = 0

var _last_pick: Dictionary = {}
var _merged: Dictionary = {}


func _rich_has(kind: StringName) -> bool:
	return rich_on and rich != null and rich.sounds.has(kind) and not (rich.sounds[kind] as Array).is_empty()


func has(kind: StringName) -> bool:
	return (sounds.has(kind) and not (sounds[kind] as Array).is_empty()) or _rich_has(kind)


## 낼 변형 목록: 끔 = 지금 것, 켬 = 지금 + 새 (rich_replace는 새 것만).
func variants(kind: StringName) -> Array:
	if not _rich_has(kind):
		return sounds.get(kind, [])
	if not _merged.has(kind):
		var add: Array = rich.sounds[kind]
		_merged[kind] = add.duplicate() if rich_replace.has(kind) else (sounds.get(kind, []) as Array) + add
	return _merged[kind]


## 무작위로 하나, 바로 전과 같은 것은 피한다 (같은 소리 연달아 → 기관총 같음).
func pick(kind: StringName, rng: RandomNumberGenerator) -> AudioStream:
	var list: Array = variants(kind)
	if list.is_empty():
		return null
	var i := rng.randi() % list.size()
	if list.size() > 1 and i == int(_last_pick.get(kind, -1)):
		i = (i + 1 + rng.randi() % (list.size() - 1)) % list.size()
	_last_pick[kind] = i
	return list[i]


func db(kind: StringName) -> float:
	if rich_on and rich_db.has(kind):
		return float(rich_db[kind])
	return float(volume_db.get(kind, 0.0))


func prio(kind: StringName) -> int:
	if rich_on and rich_prio.has(kind):
		return int(rich_prio[kind])
	return int(priority.get(kind, 1))


func max_of(kind: StringName) -> int:
	if rich_on and rich_max.has(kind):
		return int(rich_max[kind])
	return int(max_voices.get(kind, 0))


## 무작위 음높이: 끔 = pitch_range. 켬 = 음높이 있는 국악은 좁게 + 판 곡 조성 옮김.
func pitch_of(kind: StringName, rng: RandomNumberGenerator) -> float:
	if rich_on and tonal.has(kind):
		return rng.randf_range(tonal_range.x, tonal_range.y) * pow(2.0, tune_semis / 12.0)
	return rng.randf_range(pitch_range.x, pitch_range.y)


## 같이 낼 겹 [[종류, 음높이 배율], ...] (끔 = 없음).
func layers_of(kind: StringName) -> Array:
	return rich_layers.get(kind, []) if rich_on else []


## 음높이 있는 국악인지 (켰을 때만): 광폭 포효처럼 낮게 늘이는 곳이 이 소리는 제 음높이로 둔다.
func keeps_pitch(kind: StringName) -> bool:
	return rich_on and (tonal.has(kind) or kind == &"gugak_big")
