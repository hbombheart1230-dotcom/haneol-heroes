class_name HeroHpViewData
extends Resource
## 영웅 체력이 잘 보이게 하는 두 가지 (사용자 "제일 중요", 0.4.3): 발밑 작은 띠와 체력이 낮을 때 화면 가장자리 어두워짐.
## 값은 모두 데이터. 붉은 인주는 적 위험 전용이라 영웅 쪽은 옥색·먹색·한지 금빛만 쓴다 (가장자리는 16.1부터 한지 금빛: 어두운 바닥에서 먹빛이 안 보였다).

const PATH := "res://data/ui/hero_hp_view.tres"
static var _cached: HeroHpViewData

@export_group("발밑 띠")
## 체력 비율이 이 값보다 낮으면 늘 보인다 (아니면 맞거나 회복한 직후만).
@export_range(0.0, 1.0, 0.01) var always_below: float = 0.5
## 마지막으로 바뀐 뒤 이만큼(초) 보인 다음 흐려진다.
@export var hold_time: float = 2.2
@export var fade_time: float = 0.6
## 띠를 그리는 방식: 발 중심에서 아래로 얼마, 크기.
@export var offset_y: float = 50.0
@export var size: Vector2 = Vector2(132, 17)
## 채워지는 속도 (초당 비율): 회복 10%가 눈에 보이게 천천히, 깎인 자국은 조금 더 빨리 줄어든다.
@export var rise_speed: float = 0.35
@export var fall_speed: float = 0.6
@export var fill: Color = Color(0.45, 0.85, 0.45)
## 아직 차오르는 중/방금 깎인 자리 (옅은 금빛).
@export var ghost: Color = Color(0.94, 0.82, 0.5, 0.8)
@export_group("낮은 체력 가장자리")
## 체력 비율이 이 값 아래면 숨 쉬듯 어두워진다.
@export_range(0.0, 1.0, 0.01) var low_below: float = 0.3
@export var breath_period: float = 2.2
## 가장 옅을 때·짙을 때 투명도 (예고를 가리지 않게 낮게), 가장자리 깊이 (화면 짧은 쪽의 비율).
@export var edge_alpha_min: float = 0.2
@export var edge_alpha_max: float = 0.6
@export var edge_depth: float = 0.3
@export var edge_color: Color = Color(0.03, 0.03, 0.05)
## 켜지고 꺼질 때 걸리는 시간 (초).
@export var edge_ease: float = 0.5


static func get_default() -> HeroHpViewData:
	if _cached == null:
		_cached = (load(PATH) as HeroHpViewData) if ResourceLoader.exists(PATH) else HeroHpViewData.new()
	return _cached
