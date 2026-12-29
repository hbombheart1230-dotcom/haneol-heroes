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
## 종류별 늘 곱하는 음높이 (없으면 1): 맑은 3.5kHz 확인음(confirm_big)이 기계음 "삑"으로 들려 낮춘다 (사용자 36).
@export var pitch_mul: Dictionary = {}

@export_group("소리 묶음 '새로' (12-17 사용자 '소리도 좀 풍부하게')")
## rich 묶음의 변형을 지금 변형에 더하고(rich_replace 종류는 바꿈), 새 종류(서브 쿵·바람 오름·갑옷 일어섬·몸 쓰러짐)를 낸다.
@export var rich: SoundBank
## 지금 변형을 버리고 rich 것만 쓰는 종류 (국악 합성 변형을 새로 만든 것).
@export var rich_replace: Array[StringName] = []
## rich 쪽 음량·우선순위·동시 수 (새 종류 + 바꾸는 값). 없으면 지금 값.
@export var rich_db: Dictionary = {}
@export var rich_prio: Dictionary = {}
@export var rich_max: Dictionary = {}
## 같이 내는 겹: 종류 → [[겹 종류, 음높이 배율], ...] (북 처치 밑 서브 쿵, 쓰러짐 밑 몸 소리).
@export var rich_layers: Dictionary = {}
## 음높이 있는 국악 (징·편경·가야금): 무작위 폭을 좁히고(tonal_range) 판 곡 조성에 맞춰 옮긴다 (tune_semis 반음).
@export var tonal: Array[StringName] = []
@export var tonal_range: Vector2 = Vector2(0.99, 1.01)

@export_group("고름·떼 소리 (소리 점검 12-24)")
## 종류 → 변형마다 더할 dB (variants 차례). 같은 종류 안에서 어떤 파일은 13dB나 작아 같은 칼질이 들렸다 안 들렸다 했다.
## tools/audio/level_bank.py가 재서 채운다.
@export var trim_db: Dictionary = {}
## 떼 소리: 여럿이 한꺼번에 내는 종류. 'Crowd' 버스(SFX 아래)로 나가고, 중요한 순간(SfxFocus)에 이것만 낮아진다.
@export var crowd: Array[StringName] = []
## 떼 소리의 최소 간격 (초, 부탁마다 이 사이 무작위): 딱 맞춰 되풀이되는 기관총 소리를 흩뜨린다.
@export var crowd_gap: Vector2 = Vector2(0.045, 0.075)
## 같은 떼 소리가 stack_time초 안에 이어지면 하나마다 높낮이를 위아래로 stack_pitch씩 벌리고 stack_db씩 줄인다 (셋까지).
@export var stack_time: float = 0.12
@export var stack_pitch: float = 0.07
@export var stack_db: float = 1.5

## 자주 나는 소리를 더 흔든다: 종류 → Vector2(높낮이 ±몫, 크기 ±dB). pitch_range 위에 더.
@export var vary: Dictionary = {}
## 부른 쪽이 간격 0으로 불러도 지키는 간격 (초): 한 번의 기술이 같은 북을 두세 겹 내어 하나로 뭉치지 않게.
@export var hard_gap: Dictionary = {}

## 지금 판 곡에 맞춘 국악 옮김 (반음, RunMusic.cue가 StageSong.gugak_semis로 정함).
static var tune_semis: int = 0

var _last_pick: Dictionary = {}
var _merged: Dictionary = {}


func _rich_has(kind: StringName) -> bool:
	return rich != null and rich.sounds.has(kind) and not (rich.sounds[kind] as Array).is_empty()


func has(kind: StringName) -> bool:
	return (sounds.has(kind) and not (sounds[kind] as Array).is_empty()) or _rich_has(kind)


## 낼 변형 목록: 지금 + 새 (rich_replace는 새 것만, rich에 없으면 지금 것).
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


## 방금 pick으로 고른 변형에 더할 dB.
func picked_trim(kind: StringName) -> float:
	var list: Array = trim_db.get(kind, [])
	var i := int(_last_pick.get(kind, -1))
	return float(list[i]) if i >= 0 and i < list.size() else 0.0


func db(kind: StringName) -> float:
	if rich_db.has(kind):
		return float(rich_db[kind])
	return float(volume_db.get(kind, 0.0))


func prio(kind: StringName) -> int:
	if rich_prio.has(kind):
		return int(rich_prio[kind])
	return int(priority.get(kind, 1))


func max_of(kind: StringName) -> int:
	if rich_max.has(kind):
		return int(rich_max[kind])
	return int(max_voices.get(kind, 0))


## 무작위 음높이: pitch_range. 음높이 있는 국악은 좁게 + 판 곡 조성 옮김.
func pitch_of(kind: StringName, rng: RandomNumberGenerator) -> float:
	if tonal.has(kind):
		return rng.randf_range(tonal_range.x, tonal_range.y) * pow(2.0, tune_semis / 12.0)
	return rng.randf_range(pitch_range.x, pitch_range.y) * float(pitch_mul.get(kind, 1.0))


## 같이 낼 겹 [[종류, 음높이 배율], ...].
func layers_of(kind: StringName) -> Array:
	return rich_layers.get(kind, [])


## 음높이 있는 국악인지: 광폭 포효처럼 낮게 늘이는 곳이 이 소리는 제 음높이로 둔다.
func keeps_pitch(kind: StringName) -> bool:
	return tonal.has(kind) or kind == &"gugak_big"
