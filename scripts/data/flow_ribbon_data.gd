class_name FlowRibbonData
extends Resource
## 그림 없이 엔진이 그리는 큰 베기 한 벌 (12-23, FlowRibbonFx + shaders/flow_ribbon). 원소마다 이 자료만 새로 만든다 (불·눈·물·흙·독).

@export_group("색")
@export var palette: FlowPaletteData
## 밝은 결, 짙은 테의 몫.
@export var glow_k: float = 1.0
@export var ink_k: float = 0.8
## 몸을 짙게 (+ = 먹에 가까운 무거운 몸).
@export var dark: float = 0.0
@export_group("시간 (초)")
## 확 나갔다 끝에서 눌러앉는 빠르기 (작을수록 처음이 빠르다)와 다 가는 때.
@export var settle: float = 0.045
@export var draw: float = 0.3
@export var hold: float = 0.0
@export var dry: float = 0.55
## 바닥에 쓸린 결이 남았다 마르는 시간 (획이 삭기 시작한 때부터), 진하기.
@export var trace: float = 0.8
@export var trace_a: float = 0.8
## 나올 때 이미 그어진 몫 (맞는 칸에 보이게).
@export var start_k: float = 0.34
@export var flow_speed: float = 1.1
@export_group("꼴")
## 띠 깊이 = 판정 반지름의 몫 (안쪽으로). 대장의 베기는 영웅의 베기보다 커야 한다.
@export var thick: float = 0.62
## 가로·비스듬한 띠에서 바깥 가장자리가 휘는 정도 (띠 폭의 몫, 33): 가운데가 판정 끝에 닿고 양 끝은 안으로. thick와 더해 1 이하면 늘 띠 안. 0 = 곧은 줄.
@export var bow: float = 0.0
## 휜 획의 앞머리를 하얗게 달구는 세기, 위로 솟는 불 혀의 높이 (px, 0 = 없음, FlowTongue 한 번 더 그림).
@export var lead: float = 0.0
@export var tongue_px: float = 0.0
## 불 혀의 굵기 (작을수록 굵은 몇 가닥)와 밑줄이 획의 어디인가 (0 = 화면 위쪽 가장자리, 0.5 = 획 가운데).
@export var tongue_fine: float = 1.0
@export var tongue_in: float = 0.45
@export var hair_k: float = 1.0
## 채움 더하기 (+ = 꽉 찬 물, - = 성긴 바람).
@export var cover: float = 0.0
@export var powder_k: float = 0.0
## 결을 고르지 않게 (0~1): 굵은 줄 몇과 가는 털, 끝에서 가닥이 갈라짐.
@export var uneven: float = 0.0
## 판정 밖으로 흩날리는 옅은 가루의 너비 (판정 반지름의 몫). 크게 보이되 위험해 보이지 않게 — 몸은 판정 안에만.
@export var halo: float = 0.0
@export_group("끝에서 튀는 조각")
## 무기가 멈추는 끝에서 물리로 튀는 조각 (FlowBurstData의 조각 칸만 읽음). 없으면 안 튐.
@export var debris: FlowBurstData
@export_group("부딪치는 조각")
## 부딪치는 순간만 얹는 그림 조각 하나. 없으면 그래픽만.
@export var piece: FlowPieceData


func life() -> float:
	return draw + hold + maxf(dry, trace)
