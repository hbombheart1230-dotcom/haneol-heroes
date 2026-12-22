class_name BandFillRules
extends Resource
## 띠 획 공용 값 (12-23, BandMarkFx.stroke): 네모 띠·한 줄 띠의 붓 시간과 등급별 굵기. 한 곳에서만 고친다.

const PATH := "res://data/vfx/band_fill.tres"

## 등급(TierLookData.tier: 0 졸개 · 1 정예 · 2 중장 · 3 대장)별 획 폭 배율 (1 = 띠 폭 그대로, 넘지 않는다).
@export var tier_k: PackedFloat32Array = PackedFloat32Array([0.7, 0.75, 0.85, 1.0])
## 길이가 폭의 이 배를 넘으면 한 줄 띠: 서지 않고 한쪽 끝에서 다른 끝으로 지나간다.
@export var lane_ratio: float = 5.0
## 네모 띠를 베는 획: 띠 끝에서 안으로 띄우는 몫 (굵기 대비, 굵은 머리가 판정 밖으로 안 넘게), 굵기 px, 휨 (길이 대비).
@export var slash_inset: float = 0.45
@export var slash_width: float = 110.0
@export var slash_bend: float = 0.1
@export var square: ElementStrokeData
@export var lane: ElementStrokeData
## 벌이 없거나 그림이 안 적힌 적 (빈 띠가 생기지 않게).
@export var fallback: BandPieceData

static var _it: BandFillRules


static func it() -> BandFillRules:
	if _it == null:
		_it = load(PATH) as BandFillRules
	return _it


func is_lane(length: float, width: float) -> bool:
	return maxf(length, width) > minf(length, width) * lane_ratio


func width_k(tier: int) -> float:
	return tier_k[clampi(tier, 0, tier_k.size() - 1)]
