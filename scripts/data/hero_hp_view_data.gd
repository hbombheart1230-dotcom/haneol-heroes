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
## 체력 비율이 이 값 아래면 숨 쉬듯 어두워진다. 왼쪽 위 체력 띠가 빨개지고 한 번 떨리는 경계도 같은 값 (12-21 사용자 25%).
@export_range(0.0, 1.0, 0.01) var low_below: float = 0.25
@export var breath_period: float = 2.2
## 가장 옅을 때·짙을 때 투명도 (예고를 가리지 않게 낮게), 가장자리 깊이 (화면 짧은 쪽의 비율).
@export var edge_alpha_min: float = 0.2
@export var edge_alpha_max: float = 0.6
@export var edge_depth: float = 0.3
@export var edge_color: Color = Color(0.03, 0.03, 0.05)
## 켜지고 꺼질 때 걸리는 시간 (초).
@export var edge_ease: float = 0.5
## 붓 먹 얼룩이 안쪽으로 번져 드는 깊이 (화면 짧은 쪽의 비율, 12-21: 가장자리만 — 싸움을 가리지 않게)와 얼룩 한 장의 투명도.
@export var edge_blot_reach: float = 0.11
@export var edge_blot_alpha: float = 0.65
@export_group("낮은 체력 알림 (왼쪽 위 띠·진동)")
## low_below 아래면 왼쪽 위 체력 띠가 이 색 (12-21 사용자: 피 적으면 빨강 — 띠 안에만, 화면은 붉히지 않는다).
@export var low_fill: Color = Color(0.82, 0.17, 0.14)
## 옥빛 ↔ 빨강이 바뀌는 데 걸리는 실제 시간 (초).
@export var low_fill_fade: float = 0.2
## 낮을 때 발밑 띠 밑칠(붓 번짐)을 이 금빛으로: 빨간 발밑 띠가 적 머리 위 빨간 체력 띠와 헷갈리지 않게 (12-21 astra 고칠 점 1).
@export var low_foot_rim: Color = Color(0.85, 0.71, 0.43, 0.7)
## 처음 low_below 아래로 떨어질 때 한 번 떨림 (밀리초·세기, '타격 진동' 설정을 따른다). 0이면 끔.
@export var low_buzz_ms: int = 120
@export_range(0.0, 1.0, 0.01) var low_buzz_amp: float = 0.8
## 위로 올라갔다 다시 떨어져도, 앞 떨림에서 이만큼(실제 초)이 지나야 또 떤다.
@export var low_buzz_rearm: float = 8.0


static func get_default() -> HeroHpViewData:
	if _cached == null:
		_cached = (load(PATH) as HeroHpViewData) if ResourceLoader.exists(PATH) else HeroHpViewData.new()
	return _cached
