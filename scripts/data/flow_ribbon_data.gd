class_name FlowRibbonData
extends Resource
## 그림 없이 엔진이 그리는 쓸기 한 벌 (12-23, FlowRibbonFx + shaders/flow_ribbon). 원소마다 이 자료만 새로 만든다 (물·눈·흙·독).

@export_group("색")
@export var core: Color = Color(1, 0.89, 0.63)
@export var body: Color = Color(0.92, 0.38, 0.1)
@export var deep: Color = Color(0.66, 0.2, 0.03)
## 삭으며 남는 빛 (불 = 재, 물 = 거품, 눈 = 흰 가루).
@export var ash: Color = Color(0.56, 0.54, 0.525)
@export var ink: Color = Color(0.18, 0.15, 0.14)
@export var ink_k: float = 0.85
@export var glow_k: float = 1.0
@export_group("시간 (초)")
@export var draw: float = 0.2
@export var hold: float = 0.16
@export var dry: float = 0.55
## 나올 때 이미 그어진 몫 (맞는 칸에 보이게).
@export var start_k: float = 0.3
## 결이 흐르는 빠르기 (삭을 때 느려진다).
@export var flow_speed: float = 1.5
@export_group("꼴")
## 띠 폭 = 판정 반지름의 몫, 상한 px (거인).
@export var thick: float = 0.3
@export var thick_max: float = 110.0
@export var hair_k: float = 1.0
@export var tongue_k: float = 1.0
@export var gap_k: float = 1.0


func life() -> float:
	return draw + hold + dry
