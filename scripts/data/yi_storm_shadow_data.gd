class_name YiStormShadowData
extends Resource
## 칼바람 그림자 값 (YiStormShadow): 순신이 도중에 떠나면 시전 자리에 남아 이어 베는 짙은 쪽빛 먹 그림자. 그림만.

@export_group("먹빛")
## 몸 먹색, 붓결 사이 옅은 쪽빛, 몸 바깥 끊긴 옅은 붓 테 (어두운 바닥·적 무리 속에서도 꼴이 읽히게, 알파 = 세기).
@export var deep: Color = Color(0.045, 0.055, 0.15, 0.94)
@export var wash: Color = Color(0.2, 0.26, 0.56, 1.0)
@export var rim: Color = Color(0.74, 0.81, 0.95, 0.65)
@export var rim_px: float = 2.4
## 옷 농담이 비치는 몫 (순신 두정갑·전립이 읽히게), 칼날 옅은 줄 세기.
@export_range(0.0, 1.0) var detail: float = 0.9
@export_range(0.0, 1.0) var blade: float = 0.6
## 붓 가장자리: 흔들리는 폭(그림 px), 마른 붓처럼 끊기는 몫 0~1.
@export var edge_px: float = 3.0
@export_range(0.0, 1.0) var fray: float = 0.45
## 붓결 방향 (그림 px 기준).
@export var stroke: Vector2 = Vector2(0.88, -0.47)
@export_group("몸짓")
## 앞 벰 자세가 이만큼(초) 마르며 남는다, 처음 진하기.
@export var trail_life: float = 0.16
@export_range(0.0, 1.0) var trail_alpha: float = 0.45
## 막타 자세: 동작, 막타 이만큼(초) 앞부터, 앞으로 내딛는 거리(px).
@export var final_anim: StringName = &"attack3"
@export var final_lead: float = 0.16
@export var final_px: float = 46.0
@export_group("사라짐")
## 막타 뒤 머무는 시간, 붓결로 흩어지는 시간, 그만둘 때(다시 시전·쓰러짐·구역 넘기) 흩어지는 시간 (초), 흩어지며 흐르는 거리(px).
@export var hold: float = 0.1
@export var dissolve: float = 0.42
@export var vanish: float = 0.14
@export var drift_px: float = 16.0
