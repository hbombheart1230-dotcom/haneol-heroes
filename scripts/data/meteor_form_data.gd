class_name MeteorFormData
extends Resource
## 유성 변형 둘의 수치 (32): 쏟아지는 별(StarRainFx) · 꽂히는 별(StarDiveFx). 피해 비율은 MeteorSkill (패가 켠다).

const PATH := "res://data/vfx/meteor_forms.tres"

## 불덩이 꼬리가 식는 색 (머리는 흰 금).
@export var tail_color: Color = Color(0.86, 0.56, 0.16, 0.9)
@export_group("쏟아지는 별 (쓸어버리기)")
## 떨어진 자리에서 바깥으로 번지는 물결마다 유성 수, 물결의 반지름 (유성 반경의 배).
@export var rain_waves: PackedInt32Array = PackedInt32Array([4, 5, 6])
@export var rain_rings: PackedFloat32Array = PackedFloat32Array([0.5, 0.95, 1.4])
## 맞는 끝이 떨어진 자리에서 이만큼(px)을 넘지 않는다: 넓게를 다 골라 넘치면 세 물결을 같은 비율로 줄인다 (메인 12-26).
@export var rain_edge: float = 340.0
## 물결마다 유성·터짐·맞는 반경의 배: 바깥일수록 크다 (같은 그림을 찍어 놓은 듯하지 않게, 메인 12-26).
@export var rain_sizes: PackedFloat32Array = PackedFloat32Array([0.7, 1.0, 1.25])
## 처음 유성과 겹치지 않게 늦춤, 물결 사이, 물결 안의 흩어짐, 하나가 떨어지는 시간, 터짐이 남는 시간 (초).
@export var rain_wait: float = 0.15
@export var rain_wave_gap: float = 0.17
@export var rain_scatter: float = 0.07
@export var rain_fall: float = 0.24
@export var rain_glow: float = 0.42
## 떨어지기 시작하는 자리 (목표 기준 px), 유성 크기, 터짐 크기, 꼬리 굵기 (px), 꼬리가 끌리는 시간 (초).
@export var rain_from: Vector2 = Vector2(170, -330)
@export var rain_px: float = 120.0
@export var rain_land_px: float = 230.0
@export var rain_tail_px: float = 26.0
@export var rain_trail: float = 0.13
## 하나가 맞는 반경, 졸병이 바깥으로 넘어지는 거리 (px), 하나마다 흔들림.
@export var rain_radius: float = 95.0
@export var rain_push: float = 90.0
@export var rain_shake: float = 0.05
@export_group("꽂히는 별 (몰아치기)")
## 별이 하늘로 모이는 시간, 짧은 숨, 큰 유성이 떨어지는 시간, 꼬리가 끌리는 시간, 닿기 이만큼 전에 자리를 정함 (초).
@export var dive_gather: float = 0.25
@export var dive_breath: float = 0.1
@export var dive_fall: float = 0.12
@export var dive_trail: float = 0.16
@export var dive_lock: float = 0.1
## 하늘 자리 (목표 기준 px), 모이는 별 크기, 유성 크기, 흰 붓빛 꼬리 굵기 (px).
@export var dive_from: Vector2 = Vector2(200, -390)
@export var dive_star_px: float = 90.0
@export var dive_px: float = 200.0
@export var dive_tail_px: float = 44.0
## 닿은 자리에서 이 안(px, 몸 가운데까지)이면 맞는다: 그림이 솟는 폭 그대로.
@export var dive_hit: float = 80.0
## 발밑에서 좁고 높게 솟는 붓빛: 획 수, 높이, 획 굵기, 바닥 먹 튐 크기 (px), 남는 시간 (초).
@export var dive_rise_n: int = 7
@export var dive_rise: float = 250.0
@export var dive_rise_px: float = 34.0
@export var dive_splat: float = 190.0
@export var dive_glow: float = 0.36
@export var dive_shake: float = 0.45
@export var dive_stop: float = 0.05

static var _d: MeteorFormData


static func get_default() -> MeteorFormData:
	if _d == null:
		_d = load(PATH) as MeteorFormData
	return _d
