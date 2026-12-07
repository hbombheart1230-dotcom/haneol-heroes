class_name BossSpacingData
extends Resource
## 우두머리 거리 맞추기 (B, BossSpacing — 메인 12-08 사용자 승인, 광폭 밀고 당기기와 같은 묶음): 광폭 중 every초마다
## 영웅이 near 안이면 뒤로 back_px, far 밖이면 영웅 keep px 앞까지 내닫고 바로 공격. 붉은 띠 예고.

## 난이도(0 보통·1 어려움·2 지옥)마다 간격(초), 0 이하 = 안 함.
@export var every_by_mode: PackedFloat32Array = PackedFloat32Array([0.0, 6.0, 4.0])
@export var near: float = 120.0
@export var far: float = 380.0
@export var back_px: float = 200.0
@export var keep: float = 160.0
@export var max_px: float = 420.0
@export var windup: float = 0.45
@export var speed: float = 1100.0
