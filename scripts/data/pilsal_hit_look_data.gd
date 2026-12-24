class_name PilsalHitLookData
extends Resource
## 필살에 맞고·막고·피한 순간의 값 한 표 (PilsalResult, 모든 대장 공통, 12-24 사용자 "필살기를 맞으면 확실히 맞는 것처럼 하게").
## 못 움직이는 시간은 예전 (눌려 누움 1.35초)보다 짧다: 날아감 + 구름 = 0.6초, 그 뒤 바로 조작.

const PATH := "res://data/feel/pilsal_hit_look.tres"

@export_group("맞음")
## 세상이 멈추고 영웅만 흰 실루엣 (실제 초).
@export var stop: float = 0.12
@export var fly_px: float = 330.0
@export var fly_time: float = 0.4
@export var down_time: float = 0.2
## 일어난 뒤 안 맞는 초 (예전 눌려 누움과 같은 값).
@export var rise_invuln: float = 0.3
## 안 밀리는 영웅 (광개토): 날지 않고 뒤로 미끄러지며 무릎을 꿇는다 (px, 초).
@export var skid_px: float = 120.0
@export var skid_time: float = 0.3
## 화면이 맞은 쪽으로 한 번 밀리는 px, 흔들림.
@export var kick_px: float = 34.0
@export var trauma: float = 0.55
## 원소가 몸에 남는 시간, 피해 숫자 크기 (평소 글의 두 배), 가장자리 조임 세기, 체력 뭉텅이가 보이는 시간.
@export var cling: float = 0.5
@export var number_px: int = 104
@export var edge_mult: float = 1.7
@export var chunk_time: float = 0.45
@export var haptic_ms: int = 90
@export var haptic_amp: float = 1.0
@export_group("막음")
@export var block_stop: float = 0.08
@export var block_push: float = 28.0
@export_group("대장마다 (id → 조각)")
## flame 몸에 붙는 불길 높이 (0 = 없음) · n 조각 수 · px 크기 · drop 떨어지는 힘 · up 솟는 빠르기 · reach 퍼지는 몫. 색은 광폭 기운과 같은 원소색.
@export var bosses: Dictionary = {}

static var _cached: PilsalHitLookData


static func get_default() -> PilsalHitLookData:
	if _cached == null:
		_cached = load(PATH) as PilsalHitLookData if ResourceLoader.exists(PATH) else PilsalHitLookData.new()
	return _cached


func look(id: StringName) -> Dictionary:
	return bosses.get(String(id), {})
