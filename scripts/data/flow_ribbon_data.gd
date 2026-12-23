class_name FlowRibbonData
extends Resource
## 그림 없이 엔진이 그리는 쓸기 한 벌 (12-23, FlowRibbonFx + shaders/flow_ribbon). 원소마다 이 자료만 새로 만든다 (물·눈·흙·독).

@export_group("색")
@export var palette: FlowPaletteData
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
## 바깥 가장자리에서 불규칙하게 뻗는 혀 (0 = 매끈). 뻗은 혀의 끝이 판정 끝.
@export var lick_k: float = 0.0
## 그어지는 끝의 굵기 몫 (0.28 = 칼처럼 뾰족, 0.6 = 도끼처럼 무겁게).
@export var tip_k: float = 0.28
## 바깥 끝에서 흩날리는 가루 (눈·흙).
@export var powder_k: float = 0.0


func life() -> float:
	return draw + hold + dry
