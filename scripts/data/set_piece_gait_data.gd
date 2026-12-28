class_name SetPieceGaitData
extends Resource
## 달리는 걸음 한 바퀴 (35 사용자 "이동할때 떠보이는거 다 바꿔"): 칸은 시간이 아니라 나간 거리로 넘어가고, 디딘 발은 땅의 한 자리에 박혀 있다 (SetPieceGait).

@export var stride: float = 345.0  ## 한 바퀴(두 걸음)에 나가는 거리 (크기 1일 때 px)
@export var sway: float = 0.0  ## 몸이 디딜 때 눌려 늦다가 뜰 때 튀어 나가는 폭 (± px, 크기 1): 발을 박느라 그림을 늘이는 몫이 이만큼 준다
@export var cells: PackedInt32Array = PackedInt32Array([0, 1, 2, 3, 4, 5, 6, 7])  ## 걸음 차례대로 시트의 가로 칸 (한 발이 디딘 칸들은 이어져 있고 끝에서 처음으로 넘어가지 않게)
@export var shares: PackedFloat32Array = PackedFloat32Array([1, 1, 1, 0.7, 1, 1, 1, 0.7])  ## 칸마다 차지하는 거리의 몫
@export var planted: PackedInt32Array = PackedInt32Array([0, 0, 0, -1, 1, 1, 1, -1])  ## 칸마다 디딘 발 (같은 수 = 같은 디딤, -1 = 뜸)
@export var feet: PackedVector2Array = PackedVector2Array()  ## 시트의 줄마다 차례대로, 디딘 발끝의 칸 안 자리 (0~1, 뜬 칸은 더 낮은 발: 그림자 자리)
