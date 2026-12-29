class_name SetPieceCrowdData
extends Resource
## 무리 한 떼 (33 사용자 12-27 "통으로 그림이 훑고 지나가서 진짜 후졌거든"): 낱낱이 제 걸음으로 움직이는 말·군사·나비의 시트와 들쭉날쭉한 몫.
## 자리와 길은 장면이 정한다. 여기엔 저마다 다른 것(걸음 때·크기·빠르기·간격)만.

@export var tex: Texture2D
@export var cells: Vector2i = Vector2i(8, 1)  ## 시트의 칸 (가로 × 세로)
@export var first_cell: int = 0  ## 이 동작의 첫 칸
@export var frames: int = 8  ## 이 동작의 칸 수
@export var fps: float = 14.0
@export var count: int = 24
@export var size: Vector2 = Vector2(120, 120)  ## 한 칸을 그리는 크기 (px)
@export var foot: Vector2 = Vector2(0.5, 0.92)  ## 칸 안에서 발이 닿는 자리 (0~1)

@export var gait: SetPieceGaitData  ## 있으면 칸을 시간이 아니라 나간 거리로 넘기고 디딘 발을 땅에 박는다 (SetPieceGait)

@export_group("저마다 다르게 (± 몫)")
@export_range(0.0, 0.5) var uneven_size: float = 0.12
@export_range(0.0, 0.5) var uneven_fps: float = 0.15
@export_range(0.0, 0.5) var uneven_speed: float = 0.12
@export var uneven_at: Vector2 = Vector2(18, 12)  ## 제자리에서 비킨 거리 (± px)
