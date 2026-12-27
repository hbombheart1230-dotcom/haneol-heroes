class_name FlowBurstData
extends Resource
## 그림 없이 엔진이 그리는 터짐 한 벌 (12-23, FlowBurstFx + shaders/flow_burst). 원소마다 이 자료와 색(FlowPaletteData)만 새로.

@export var palette: FlowPaletteData
## 셰이더 불덩이를 그리나. 끄면 그림 조각과 튀는 조각만 (불혀가 낙엽처럼 보였다, 메인 12-23).
@export var fire: bool = true
## 터지는 순간만 얹는 그림 조각 하나.
@export var piece: FlowPieceData
@export_group("시간 (초)")
@export var pop: float = 0.024
## 하얗게 밝은 덩어리가 떠 있는 초.
@export var flash: float = 0.06
@export var burn_from: float = 0.1
@export var burn_time: float = 0.42
@export var smoke_from: float = 0.1
@export var smoke_time: float = 0.8
@export_group("꼴")
@export var spike_k: float = 1.0
@export var rough: float = 1.0
## 짙은 테 두께 (바닥과 떼는 선).
@export var rim_w: float = 0.1
@export var smoke_a: float = 0.78
## 터지는 동안만 밑에 깔리는 그늘 (바닥에 남지 않는다).
@export var shade_a: float = 0.42
@export_group("조각 (사금파리·얼음·돌)")
@export var shards: int = 6
@export var sparks: int = 3
@export var shard_px: Vector2 = Vector2(10, 18)
## 조각의 길쭉함 (1 = 돌, 2.5쯤 = 나뭇조각): 길이에 곱하고 폭은 그만큼 줄인다.
@export var shard_long: float = 1.0
@export var shard_color: Color = Color(0.62, 0.38, 0.245)
@export var shard_edge: Color = Color(0.84, 0.61, 0.44)
@export var shard_dark: Color = Color(0.2, 0.12, 0.085)
## 던져진 쪽으로 쏠림 (라디안, 작을수록 모인다), 날아가는 거리 (판정 반지름의 몫), 솟는 빠르기, 떨어지는 힘, 튕김.
@export var spread: float = 1.05
@export var reach: Vector2 = Vector2(0.45, 0.95)
@export var up: Vector2 = Vector2(230, 380)
@export var gravity: float = 1100.0
@export var bounce: float = 0.4
@export var trail_time: float = 0.15
@export var shard_life: float = 1.05


func life() -> float:
	return maxf(smoke_from + smoke_time * 1.1, shard_life)
