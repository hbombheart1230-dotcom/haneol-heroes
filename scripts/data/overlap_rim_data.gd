class_name OverlapRimData
extends Resource
## 큰 적 몸과 겹칠 때 영웅 먹 테두리 (메인 12-14, 오이당 거인에서 시작한 공용 규칙): 영웅 발이 대장급 적의 몸 그림 안에 들면
## 영웅 둘레에 얇은 먹 테두리를 켜 읽히게 한다 (EvadeRim의 늘 테두리 자리, HeroOverlap이 판정). 적은 불투명 그대로, 빨강·금색 안 씀.

const PATH := "res://data/feel/overlap_rim.tres"

## 테두리 색 (먹빛). 알파 0이면 이 규칙을 끈다.
@export var color: Color = Color(0.07, 0.06, 0.05, 0.85)
## 테두리 굵기 (px, 화면 기준 영웅 그림 둘레).
@export var width_px: float = 2.5
## 이 등급 이상의 적만 본다 (TierLookData.tier: 0 졸병·1 정예·2 중장·3 대장).
@export_range(0, 3) var min_tier: int = 3
## 적 그림 사각형에서 덜어 낼 몫 (그림 칸의 빈 가장자리): 왼·오 각각, 위, 아래.
@export var inset_side: float = 0.22
@export var inset_top: float = 0.12
@export var inset_bottom: float = 0.04
## 판정 간격 (초): 매 프레임이 아니라 이만큼마다 한 번 (싼 판정).
@export var check_time: float = 0.1


static var _default: OverlapRimData


static func get_default() -> OverlapRimData:
	if _default == null:
		_default = load(PATH) as OverlapRimData
		if _default == null:
			_default = OverlapRimData.new()
	return _default
