class_name ImpactExtrasData
extends Resource
## 맞음 덧그림 수치 (ImpactExtras, 시험 12-16 안 다·라). 켜기 칸(*_on)은 시험 스위치 (data/feel/test_toggles.tres) — 기본 끔.
## 다 = 붓 물보라 넘김 그림 (Codex image_gen 12칸 한 장), 라 = 먹 부스러기·물보라 입자 (GPUParticles2D) + 맞는 순간 화면 일렁임.

@export_group("다 넘김 그림")
@export var flip_on: bool = false
@export var flip_sheet: Texture2D
@export var flip_cols: int = 4
@export var flip_rows: int = 3
@export var flip_fps: float = 30.0
## 화면 지름(px). 색은 그림에 곱한다 (순신 쪽빛 '나').
@export var flip_size: float = 215.0
@export var flip_color: Color = Color(0.85, 0.93, 1, 0.7)
## 적 자리에서 기술 방향으로 민 거리(px): 적 몸 아래에 다 가리지 않게.
@export var flip_push: float = 70.0
@export_group("라 입자")
@export var part_on: bool = false
@export var part_tex: Texture2D
## 맞을 때 적 자리에서 튀는 먹 부스러기.
@export var hit_amount: int = 18
## 맞을 때 튀는 폭(도): 기술이 나간 쪽으로 (사방으로 터지면 둥근 폭발로 읽힘, Codex 12-16).
@export var hit_spread_deg: float = 80.0
@export var hit_life: float = 0.4
@export var hit_speed: Vector2 = Vector2(320, 720)
@export var hit_size: Vector2 = Vector2(0.08, 0.2)
## 휘두를 때 부채 쪽으로 흩는 물보라.
@export var swing_amount: int = 26
@export var swing_life: float = 0.45
@export var swing_speed: Vector2 = Vector2(380, 820)
@export var swing_spread_deg: float = 60.0
@export var part_color: Color = Color(0.1, 0.16, 0.24, 0.95)
@export var part_damping: float = 600.0
@export_group("라 화면 일렁임")
@export var shock_on: bool = false
@export var shock_time: float = 0.13
@export var shock_radius: float = 150.0
## 밀어내는 세기 (UV, 작게).
@export var shock_strength: float = 0.012
@export var shock_width: float = 0.18
