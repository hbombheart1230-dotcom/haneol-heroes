class_name MeteorFormData
extends Resource
## 유성 변형 둘의 수치 (32): 쏟아지는 별(StarRainFx) · 꽂히는 별(StarDiveFx). 피해 비율은 MeteorSkill (패가 켠다).

const PATH := "res://data/vfx/meteor_forms.tres"

@export_group("쏟아지는 별 (쓸어버리기)")
## 떨어진 자리에서 바깥으로 번지는 물결마다 별 수, 물결의 반지름 (유성 반경의 배).
@export var rain_waves: PackedInt32Array = PackedInt32Array([5, 8, 11])
@export var rain_rings: PackedFloat32Array = PackedFloat32Array([0.75, 1.5, 2.25])
## 물결 사이, 물결 안의 흩어짐, 별 하나가 떨어지는 시간, 떨어진 별빛이 남는 시간 (초).
@export var rain_wave_gap: float = 0.17
@export var rain_scatter: float = 0.09
@export var rain_fall: float = 0.24
@export var rain_glow: float = 0.42
## 떨어지기 시작하는 자리 (목표 기준 px), 별 크기, 떨어진 별빛 크기, 꼬리 굵기 (px).
@export var rain_from: Vector2 = Vector2(120, -300)
@export var rain_px: float = 96.0
@export var rain_land_px: float = 210.0
@export var rain_tail_px: float = 30.0
## 별 하나가 맞는 반경, 졸병이 바깥으로 밀리는 거리 (px).
@export var rain_radius: float = 62.0
@export var rain_push: float = 50.0
@export_group("꽂히는 별 (몰아치기)")
@export var dive_stars: int = 3
## 도는 시간 (첫 별이 떠나기까지), 별 사이, 날아가 꽂히는 시간, 꽂힌 채 빛나는 시간 (초).
@export var dive_wait: float = 0.3
@export var dive_gap: float = 0.24
@export var dive_time: float = 0.22
@export var dive_stay: float = 0.45
## 별 크기 (첫 별 → 마지막 별), 꼬리 굵기 (px), 길이 옆으로 휘는 몫, 꽂힌 별 크기 (적 키의 배).
@export var dive_px: Vector2 = Vector2(130, 200)
@export var dive_tail_px: float = 60.0
@export var dive_bow: float = 0.45
@export var dive_stick: float = 2.3
@export var dive_shake: float = 0.25

static var _d: MeteorFormData


static func get_default() -> MeteorFormData:
	if _d == null:
		_d = load(PATH) as MeteorFormData
	return _d
