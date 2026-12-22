class_name BandFillRules
extends Resource
## 띠 채우기 공용 값 (12-23, BandScatterFx): 등급별 수·한 화면 상한·한 줄 띠 훑기. 한 곳에서만 고친다.

const PATH := "res://data/vfx/band_fill.tres"

## 등급(TierLookData.tier: 0 졸개 · 1 정예 · 2 중장 · 3 대장)별 조각 수 배율.
@export var tier_k: PackedFloat32Array = PackedFloat32Array([0.35, 0.45, 0.65, 1.0])
## 한 화면에 살아 있는 조각 상한 (여러 줄이 겹치는 뽑기 기술). 넘으면 새 띠가 남은 몫만, 그래도 least는 뜬다.
@export var cap: int = 220
@export var least: int = 10
## 길이가 폭의 이 배를 넘으면 한 줄 띠: 제자리에서 피지 않고 한쪽 끝에서 다른 끝으로 훑고 지나간다.
@export var lane_ratio: float = 5.0
## 네모 띠 길이가 조각 길이의 이 배보다 짧으면 조각을 그만큼 줄인다.
@export var short_k: float = 2.6
@export var lane_count: int = 60
## 훑는 시간(초), 맞는 순간 이미 간 몫 (영웅 자리에 거의 닿은 채로 시작 — 피해와 그림이 같은 순간).
@export var lane_sweep: float = 0.2
@export var lane_head_start: float = 0.55
@export var lane_drift: float = 170.0
@export var lane_life: Vector2 = Vector2(0.18, 0.3)
## 벌이 없거나 조각이 안 적힌 적 (빈 띠가 생기지 않게).
@export var fallback: BandPieceData

static var _it: BandFillRules


static func it() -> BandFillRules:
	if _it == null:
		_it = load(PATH) as BandFillRules
	return _it


func is_lane(length: float, width: float) -> bool:
	return length > width * lane_ratio


func count_for(piece: BandPieceData, length: float, width: float, tier: int) -> int:
	var k := tier_k[clampi(tier, 0, tier_k.size() - 1)]
	if is_lane(length, width):
		return maxi(roundi(lane_count * k * clampf(length / 1500.0, 0.3, 1.0) * clampf(width / 100.0, 1.0, 1.8)), 1)
	return maxi(roundi(piece.count * k * clampf(length * width / 80960.0, 0.5, 1.6)), 1)
