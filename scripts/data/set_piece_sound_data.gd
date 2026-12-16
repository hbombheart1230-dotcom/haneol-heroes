class_name SetPieceSoundData
extends Resource
## 역사 장면의 소리·진동 박자 (12-16 사용자 "소리도 없고 썰렁하네 순식간이고"). 시간은 모두 장면 시간 u
## (치는 순간 = 0, 예고 중 음수 — 예고 시작은 -warn_time). 소리는 저장소 효과음 묶음(sfx_bank)의 이름만 쓴다:
## 크기·버스(SFX)·목소리 수는 묶음이 정한다. 진동은 Feedback.haptic 길 (설정 "진동" 끄면 안 남, 간격 규칙 따름).

## 한 번씩 내는 소리 (조짐 북·징, 날아오는 휙, 뒤끝 여운): 세 배열은 같은 길이.
@export var cue_u: PackedFloat32Array = PackedFloat32Array()
@export var cue_kind: Array[StringName] = []
@export var cue_pitch: PackedFloat32Array = PackedFloat32Array()

## 쏟아지는 소리 (꽂힘·부딪힘 여러 겹): patter_from~patter_to 동안 patter_count번, 이름은 patter_kind를 돌아가며.
## 때는 고르게 나눈 뒤 칸 안에서 흔듦 (한 번에 몰리지 않게). 높이는 patter_pitch 범위에서 무작위.
@export var patter_kind: Array[StringName] = []
@export var patter_count: int = 0
@export var patter_from: float = 0.0
@export var patter_to: float = 0.0
@export var patter_pitch: Vector2 = Vector2(0.9, 1.1)

## 정점 진동 (u = 0): 마무리 일격과 같은 세기 (CombatFeelData.haptic_finisher_* 40ms·0.8). 0ms면 없음.
@export var peak_ms: int = 40
@export var peak_amp: float = 0.8
## 가벼운 진동 때들 (꽂힘 물결 등): haptic_ms·haptic_amp.
@export var haptic_u: PackedFloat32Array = PackedFloat32Array()
@export var haptic_ms: int = 14
@export var haptic_amp: float = 0.35
