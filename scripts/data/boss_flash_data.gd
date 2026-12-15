class_name BossFlashData
extends Resource
## 대장급 맞음 번쩍 (사용자 12-15 A+B): 대장을 여러 번 치는 공격이 번쩍을 계속 다시 걸고, 멈춤·느려짐이 그 시간을 늘려
## 대장 몸이 싸우는 시간의 절반 가까이 실루엣으로 덮였다 (PC 와키, 칼 갈래 판 52%, 가장 긴 이어짐 2.5초).
## B: 대장급 번쩍은 flash_time초, 실제 시간으로 센다 (멈춤·느려짐으로 늘지 않음).
## A: 번쩍이 끝난 뒤 relock_time초 동안은 다시 번쩍하지 않는다.
## 잡몹·정예는 그대로 (CombatFeelData.flash_time, 게임 시간).

const PATH := "res://data/feel/boss_flash.tres"

## 이 등급부터 (TierLookData.tier: 0 졸병, 1 정예, 2 중간 우두머리, 3 우두머리).
@export var min_tier: int = 3
## 대장급 번쩍 길이 (실제 초).
@export var flash_time: float = 0.06
## 번쩍이 끝난 뒤 다시 번쩍하지 않는 시간 (실제 초).
@export var relock_time: float = 0.3

static var _cached: BossFlashData


static func get_default() -> BossFlashData:
	if _cached == null:
		_cached = load(PATH) as BossFlashData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = BossFlashData.new()
	return _cached
