class_name BandPieceData
extends Resource
## 띠가 맞는 순간 띠를 채우는 조각 하나 (12-23 '띠가 맞는데 아무것도 안 보임'). 벌(EnemyFxSet.band_piece)마다 한 가지, 그 적이 이미 쓰는 그림에서.
## 수·시간·상한은 공용 (BandFillRules). 고리·보라·붉은 채움 없음.

@export var tex: Texture2D
## 조각 크기(px, 가로 = 나아가는 쪽). 한 줄 띠처럼 좁으면 폭에 맞춰 줄인다.
@export var size: Vector2 = Vector2(100, 60)
## 네모 띠 가장자리에서 띄울 px (조각이 밖으로 안 나가게).
@export var edge: float = 44.0
## 처음 도는 각 범위(rad). 한 줄 띠에서는 거의 안 돈다.
@export var turn: float = 0.45
## 네모 띠(320×253) 하나를 채우는 대장급 수.
@export var count: int = 32
## 그림의 굵은 머리가 왼쪽이면 켠다: 한 줄 띠를 훑을 때 머리가 앞서게 돌린다.
@export var head_left: bool = false
