class_name EventArtData
extends Resource
## 전장 사건의 바닥 그림 (EventArt, 31): 먹 번짐·테 대신 그 사건이 보이는 그림 — 눈보라·눈사태·소용돌이. 그림만, 자리·때·판정은 BattleEventData.

enum Kind { BLIZZARD, AVALANCHE, WHIRL, POOL }

@export var kind: Kind = Kind.BLIZZARD
@export var palette: FlowPaletteData
## 끝난 뒤 꼬리부터 걷히는 초.
@export var clear_time: float = 0.6
@export_group("눈보라")
## 바람 줄기의 빠르기 px/s: 예고 처음 → 부는 동안.
@export var speed: Vector2 = Vector2(260, 620)
@export_group("눈사태")
@export var slide: SnowSlideData
## 치기 전 이 초 동안 눈의 앞 끝이 자리 위 끝에서 아래 끝까지 내려온다 (칠 때 닿는다). 친 뒤 덮여 있는 초.
@export var fall_time: float = 0.45
@export var stay_time: float = 0.35
## 굴러오는 덩이 (EventSlide): 큰 것과 중간의 수·다 자란 반지름 px. 치기 전 roll_time초(저마다 조금 짧게) 동안 띠 위 run_up px에서 drop_px 높이로 튀어 들어와 구른다.
@export var big: int = 3
@export var big_px: Vector2 = Vector2(56, 78)
@export var mid: int = 5
@export var mid_px: Vector2 = Vector2(20, 40)
@export var roll_time: float = 0.95
@export var run_up: float = 110.0
@export var drop_px: float = 48.0
## 떠날 때의 크기 (다 자란 것의 몫)와 큰 덩이가 깨지는 조각 수.
@export var grow_from: float = 0.42
@export var shards: int = 10
@export_group("소용돌이")
## 도는 빠르기 (초당 라디안): 예고 처음 → 끄는 동안.
@export var spin: Vector2 = Vector2(0.7, 2.6)


## 친 뒤에만 보이는 그림: 예고는 붓 고리·번짐 그대로 (먹물 웅덩이 33).
func after_only() -> bool:
	return kind == Kind.POOL


func shader() -> Shader:
	match kind:
		Kind.BLIZZARD:
			return EventArt.WIND
		Kind.AVALANCHE:
			return EventArt.SHADE
		Kind.POOL:
			return EventArt.POOL
	return EventArt.WHIRL
