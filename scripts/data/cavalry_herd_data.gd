class_name CavalryHerdData
extends Resource
## 아군 기병 무리 (33, 만주 고구려 기병 돌격): 구운 달리기 한 줄(오른쪽 방향, ally_goguryeo_cav)에서 말마다 제 칸·박자·크기로 찍는다.
## 한 장 그림을 밀지 않는다: 말마다 시작 위상·배속·크기·뜸·간격 흔들림·들어오는 때가 다르다. 한 노드의 _draw 하나로 묶여 그려진다.

## 달리기 시트 (칸 가로 한 줄), 칸 수, 칸 한 변(px), 시트 한 바퀴 길이(초).
@export var sheet: Texture2D
@export var frames: int = 12
@export var frame_px: int = 192
@export var cycle: float = 0.5833
## 그리는 크기 (월드 px 배율, 적 고리 기마 sprite_scale과 같은 몸 크기).
@export var body_scale: float = 1.33
## 줄(쐐기): 맨 앞 하나 → 뒤로 갈수록 넓어진다. 앞뒤 줄 간격(px), 옆 간격(px), 줄·말마다 어긋나는 폭(px).
@export var rows: PackedInt32Array = PackedInt32Array([1, 2, 3, 3, 4])
@export var row_gap: float = 90.0
@export var lane_gap: float = 96.0
@export var jitter: Vector2 = Vector2(16, 12)
## 말마다 다른 값의 폭: 크기 배, 다리 박자 배속 (1 = 시트 그대로), 달리는 때 위아래 뜸(px), 간격이 흔들리는 폭(px).
@export var size_range: Vector2 = Vector2(0.92, 1.08)
@export var gait: float = 0.86
@export var gait_spread: float = 0.07
@export var hop: float = 5.0
@export var drift: float = 8.0
## 1배속 달리기에 몸이 가는 빠르기 (px/초, 칸 기준 — 요동 기마 3D 자료 run_px_per_sec). 줄은 run_px × gait × body_scale로 가서 발이 미끄러지지 않는다.
@export var run_px: float = 191.7

## 그림자 (먹 번짐 그림 한 장, 말마다 제 크기)와 색.
@export var shadow_tex: Texture2D
@export var shadow_color: Color = Color(0.06, 0.05, 0.04, 0.34)
@export var shadow_size: Vector2 = Vector2(150, 56)
@export var seed_value: int = 395
