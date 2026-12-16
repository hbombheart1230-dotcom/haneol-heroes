class_name ImpactExtrasData
extends Resource
## 맞음 덧그림 수치 (ImpactExtras, 12-16 사용자 고름 '라'): 먹 튀김 입자 (GPUParticles2D, 휘두를 때·맞을 때) + 맞는 순간 화면 일렁임.
## heroes에 든 영웅의 기술만 (영웅이 늘면 이름과 색만 더한다).

## 영웅 id → {"color": 먹 튀김 색}. 순신 쪽빛 먹, 광개토 짙은 먹 (파랑·보라 없음), 사임당 먹 + 보랏빛 꽃잎.
## 덧붙임 (없으면 순신·광개토처럼): "swing": false = 쓸 때 물보라 없음, "shock": false = 맞을 때 일렁임 없음
## (세종은 해시계 박동만 SundialSkill.pulse_ripple, 사임당은 물 위 물감이 아니라 끔), "dot_k": 먹 튀김 크기 배율, "dot_n": 수,
## "fleck_color": 있으면 별 부스러기도 (세종), "petal_color": 있으면 맞음 튀김 두 번에 한 번은 꽃잎 petal_tex (사임당),
## "projectile": true = 날아가는 탄(글자)이 맞혀도.
@export var heroes: Dictionary = {}
@export var part_tex: Texture2D
## 별 부스러기 그림 (세종: 먹 방울 곁에 작은 별빛).
@export var fleck_tex: Texture2D
@export var fleck_amount: int = 6
@export var fleck_size: Vector2 = Vector2(0.08, 0.14)
## 꽃잎 그림 (매화 그림 plum.png에서 떼어 낸 꽃잎 한 장, 사임당 12-16).
@export var petal_tex: Texture2D
@export_group("맞을 때 먹 튀김")
@export var hit_amount: int = 18
## 튀는 폭(도): 기술이 나간 쪽으로 (사방으로 터지면 둥근 폭발로 읽힘, Codex 12-16).
@export var hit_spread_deg: float = 80.0
@export var hit_life: float = 0.4
@export var hit_speed: Vector2 = Vector2(320, 720)
@export var hit_size: Vector2 = Vector2(0.08, 0.2)
## window초 안에 맞음 튀김 상한 (여러 적을 한꺼번에 쳐도 입자가 쌓이지 않게).
@export var hit_max_per_window: int = 4
@export var hit_window: float = 0.1
@export_group("휘두를 때 물보라")
@export var swing_amount: int = 26
@export var swing_life: float = 0.45
@export var swing_speed: Vector2 = Vector2(380, 820)
@export var swing_spread_deg: float = 60.0
## 영웅에서 앞쪽으로 띄운 거리(px).
@export var swing_ahead: float = 40.0
@export_group("입자 공통")
@export var part_damping: float = 600.0
@export_group("맞는 순간 화면 일렁임")
@export var shock_time: float = 0.13
@export var shock_radius: float = 150.0
## 밀어내는 세기 (UV, 작게).
@export var shock_strength: float = 0.012
@export var shock_width: float = 0.18
## 일렁임 사이 최소 간격(초): 한 번 쓴 기술에 한 번 (화면 복사가 몰리지 않게).
@export var shock_gap: float = 0.25
