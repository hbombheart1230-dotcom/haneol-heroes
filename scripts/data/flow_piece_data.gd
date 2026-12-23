class_name FlowPieceData
extends Resource
## 부딪치는 순간에 잠깐 찍는 그림 조각 하나 (12-23, FlowPieceFx + shaders/flow_piece). 이미 있는 그림의 한 부분만 쓴다 — 주인공은 그래픽 띠.

@export var art: Texture2D
## 쓰는 부분의 가운데와 반 폭 (그림의 몫 0~1).
@export var part_at: Vector2 = Vector2(0.5, 0.5)
@export var part_half: Vector2 = Vector2(0.5, 0.5)
## 그림의 제 색을 그대로 (아니면 원소의 색 벌로 다시 입힘).
@export var own_colour: bool = false
@export var gain: float = 1.0
## 크기 = 판정 반지름의 몫 (작게).
@export var size: float = 0.6
## 나오기까지, 떠 있는 시간 (초).
@export var wait: float = 0.07
@export var time: float = 0.15
## 띠 위 자리: x 길 (0 꼬리 → 1 끝), y 폭 (0 안 → 1 밖).
@export var at: Vector2 = Vector2(0.82, 0.6)
