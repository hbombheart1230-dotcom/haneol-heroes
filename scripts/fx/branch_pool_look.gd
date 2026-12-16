class_name BranchPoolLook
extends Resource
## 먹 옮겨 번짐 그림 수치만 (BranchPoolLayer가 그린다, 동작 BranchRulePool와 나눔). 옅은 먹 번짐 — 바닥 위·몸 아래,
## 처음 open_time초에 퍼지고 끝 40%에 옅어진다. 검은 먹이라 빨간 예고와 다름.

@export var tex: Texture2D
@export var color: Color = Color(0.08, 0.07, 0.1, 0.3)
@export var open_time: float = 0.2
@export var erode_from: float = 0.6
## 그림 반경 = 판정 반경 × draw_scale (붓 번짐 가장자리 여백).
@export var draw_scale: float = 1.15
