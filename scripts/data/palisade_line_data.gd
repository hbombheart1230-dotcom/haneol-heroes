class_name PalisadeLineData
extends SetPieceSceneData
## 대마도 (33): 목책 세 줄이 화면 아래부터 위로 솟는다. 줄마다 깎은 말뚝이 적 쪽으로 비스듬히 하나씩 박히고, 큰 타에 말뚝 사이로 조선 군사의 창이 한꺼번에 찌르고 나온 뒤 아랫줄부터 가라앉는다.
## 줄의 자리와 때는 판정과 같은 획 (BattleEventData.sweep.strokes, 획 하나 = 줄 하나). 때 u는 AllyShow와 같다 (큰 타 = 0).

@export var stake: SetPieceCrowdData  ## 말뚝 그림과 크기. count = 줄마다 수.
@export var posts: Array[Rect2] = []  ## 그림 안 말뚝 하나씩 (0~1): 깎은 끝 → 밧줄 바로 위
@export var shoulder: PackedFloat32Array = PackedFloat32Array()  ## posts마다 깎은 끝이 제 굵기가 되는 높이 (조각 안 0~1)
@export var trunk: Rect2  ## 그림 안 몸통 조각 (posts와 아래 끝이 같음): 되비춰 가며 아래로 잇는다
@export var wood: Color = Color(1.16, 1.1, 0.96)  ## 갓 깎은 나무색
@export var edge: Color = Color(0.13, 0.09, 0.07, 0.95)  ## 말뚝 둘레의 먹 테
@export var edge_px: float = 4.0
@export var rise: Vector2 = Vector2(0.045, 0.06)  ## 솟는 시간 (빠르게는, 느리게는)
@export var overshoot: float = 0.4  ## 솟을 때 넘치는 몫 (튀었다 멈춤)
@export var settle: float = 0.16
@export var last_row: float = 1.35  ## 마지막 줄(맨 위, 큰 타) 말뚝의 크기 배율, 다시 솟는 몫은 두 배
@export var lean: Vector2 = Vector2(13.0, 8.0)  ## 적 쪽으로 기운 각도, 말뚝마다 다른 몫(±)
@export var lunge: Vector2 = Vector2(0.2, 0.2)  ## 큰 타에 다시 솟는 몫, 가라앉는 시간(초)
@export var sink: Vector3 = Vector3(0.36, 0.11, 0.12)  ## 스러지기: 아랫줄이 시작하는 때, 줄마다 늦은 몫, 한 줄 안에서 끝까지 번지는 시간
@export var sink_time: float = 0.16
@export var hero_clear: float = 120.0  ## 영웅·적장 옆 이만큼(px) 안에서 몸을 가리는 말뚝은 몸 아래로

@export_group("말뚝 사이의 창")
@export var men: SetPieceCrowdData  ## 찌르는 군사 (첫 칸부터: 당김 · 뻗음 · 뻗음 · 거둠). count = 줄마다 수.
@export var spear: Texture2D
@export var spear_uv: PackedVector2Array = PackedVector2Array()  ## 창 그림 안의 촉 끝, 자루 끝 (0~1)
@export var spear_side: Vector2 = Vector2(12, 12)  ## 창 그림에서 자루의 왼쪽·오른쪽 폭 (그림 px)
@export var spear_size: Vector2 = Vector2(38, 270)  ## 화면의 폭, 길이 (px)
@export var grip: Vector3 = Vector3(0.7, 0.505, 0.68)  ## 칸 안의 앞손 자리(0~1), 그 앞으로 나온 창의 몫
@export var aim_deg: Vector2 = Vector2(-26.0, 14.0)  ## 창이 향하는 각도의 한계 (위, 아래)
@export var stab: Vector4 = Vector4(-0.1, -0.016, 0.22, 0.36)  ## 나오기 시작 · 다 뻗음 · 거두기 시작 · 다 들어감
@export var stab_back: float = 70.0  ## 말뚝 뒤에서 뻗어 나오는 거리 (px)
@export var men_clear: float = 95.0  ## 영웅 옆 이만큼(px) 안에는 서지 않는다

@export_group("밑동에서 튀는 흙")
@export var soil: SetPieceCrowdData  ## 튀는 흙덩이 (여섯 칸: 솟음 → 떨어짐)
@export var soil_life: float = 0.42
@export var soil_color: Color = Color(1.0, 0.86, 0.68, 1.0)

@export_group("흙먼지")
@export var dust: float = 0.24  ## 크기 (화면 폭 몫)
@export var dust_life: float = 0.4
@export var dust_color: Color = Color(0.8, 0.68, 0.5, 0.9)


func painter() -> String:
	return "res://scripts/world/hazards/palisade_line_painter.gd"


func after_time() -> float:
	return sink.x + sink.y * 2.0 + sink.z + sink_time


func warm_textures() -> Array[Texture2D]:
	return [stake.tex, soil.tex, men.tex, spear]
