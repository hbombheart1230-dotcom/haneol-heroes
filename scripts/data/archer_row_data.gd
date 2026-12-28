class_name ArcherRowData
extends Resource
## 화면 가장자리의 아군 궁수들 (요동 화살 비, 36): 한 걸음 나와 서서 차례마다 메기고 → 당기고 → 놓고, 다 쏘면 한 걸음 물러난다.
## 시트는 궁수마다 한 줄, 칸은 나옴 · 메김 · 반 당김 · 다 당김 · 놓음.

@export var crowd: SetPieceCrowdData
@export var spots: PackedVector2Array  ## 서는 자리 (화면 몫, 발)
@export var lead: float = 0.62  ## 놓은 화살이 떨어져 닿기까지 (초)
@export var late: float = 0.14  ## 궁수마다 늦는 폭 (초)
@export var step_time: float = 0.2  ## 나오는·물러나는 한 걸음
@export var step_far: float = 170.0  ## 그 걸음의 거리 (px)
@export var ready: float = 0.3  ## 첫 발 앞서 나와 있는 시간 (초)
@export var linger: float = 0.5  ## 마지막 발 뒤 서 있는 시간 (초)
@export var kick: float = 7.0  ## 놓을 때 몸이 밀리는 거리 (px)
@export var hand: Vector2 = Vector2(34.0, -104.0)  ## 놓을 때 활의 자리 (발에서 px)
@export var aim_deg: float = -58.0  ## 쏘아 올리는 각
@export var shot_speed: float = 1500.0  ## px/초
@export var shot_life: float = 0.2
@export var shadow: Vector2 = Vector2(96.0, 26.0)
@export var shadow_color: Color = Color(0.02, 0.03, 0.06, 0.6)
