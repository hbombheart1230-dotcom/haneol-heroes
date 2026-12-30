class_name SundialFormData
extends Resource
## 해시계 변형 둘의 수치 (32): 도는 그늘(SundialTurnFx) · 멎은 바늘(SundialStabFx). 피해 비율은 SundialSkill (패가 켠다).

const PATH := "res://data/vfx/sundial_forms.tres"

## 마지막 바퀴가 끝난 뒤 시작까지 (초): 판이 깨져 흩어질 때.
@export var wait: float = 0.05
## 마지막 타 뒤 남은 그늘 그림이 판 전체로 고르게 옅어져 사라지는 시간 (초, SundialShade.ink; 느려짐은 그대로).
@export var shade_out: float = 0.3
@export_group("미리 알림 (판이 도는 동안, SundialForms.Omen)")
## 바늘의 끝과 축 뒤 뿌리 (px), 도는 내내 굵어지는 바늘의 굵기 (px, 처음 → 끝), 도는 그늘이 바늘 뒤로 벌어지는 각 (라디안, 끝).
@export var needle_reach: float = 360.0  ## 맞는 끝 340 + 졸병 몸 20
@export var needle_back: float = 60.0
@export var omen_thick: Vector2 = Vector2(220, 340)
@export var omen_wake: float = 1.2
## 멎은 바늘: 판에서 떠오르듯 그림자가 처지는 거리 (px, 끝).
@export var omen_lift: float = 26.0
@export_group("도는 그늘 (쓸어버리기)")
## 한 바퀴 도는 시간, 돌기 전에 뜸 들이는 시간, 다 돌고 걷히는 시간 (초).
@export var turn_time: float = 0.62
@export var turn_grow: float = 0.1
@export var turn_fade: float = 0.2
## 맞는 끝 (px, 몸 가운데까지; 그림의 끝은 needle_reach), 뒤에 끌리는 잔상의 수와 사이 각.
@export var turn_reach: float = 340.0
## 바늘의 두께만큼 뒤까지 맞는 각 (라디안): 바늘에 막 밟힌 적도 맞는다.
@export var turn_band: float = 0.3
## 바늘 뒤로 끌리는 그늘 (해시계 판 그림의 눈금 자리): 벌어지는 각 (라디안), 짙기.
@export var turn_wake: float = 2.4
@export var wake_color: Color = Color(1, 1, 1, 0.85)
## 바늘이 끄는 금빛 붓 띠 (33): 큰 획과 안쪽 가는 획의 자리 (needle_reach의 몫), 큰 획의 반 굵기 (px), 가는 획의 굵기 몫, 띠의 길이 (라디안).
@export var turn_brush_at: Vector2 = Vector2(0.878, 0.47)
@export var turn_brush_px: float = 43.0
@export var turn_brush_thin: float = 0.45
@export var turn_brush_long: float = 2.4
@export var turn_trails: int = 2
@export var turn_gap: float = 0.13
## 닿은 졸병이 느려지는 정도와 시간 (초), 제자리에서 젖혀지는 크기, 흔들림. 대장·중장은 맞지 않는다 (떼의 몫, 메인 12-26).
@export var turn_slow: float = 0.35
@export var turn_slow_time: float = 1.2
@export var turn_flinch: float = 1.35
@export var turn_shake: float = 0.06
@export_group("멎은 바늘 (몰아치기)")
## 바늘이 돌아 적을 가리키기까지, 멎어 들리는 시간, 꽂히는 시간, 걷히는 시간 (초).
@export var stab_rise: float = 0.28
@export var stab_hold: float = 0.12
@export var stab_fall: float = 0.08
@export var stab_stay: float = 0.5
## 닿기 이만큼 전에 자리를 정함 (초), 그 자리에서 맞는 반경 (px, 몸 반지름은 따로).
@export var stab_lock: float = 0.1
@export var stab_hit: float = 60.0
## 바늘이 적어도 도는 각, 멎으며 되튀는 각 (라디안), 꽂히기 전 들리는 거리 (px, 몸 반지름의 stab_lift_body배를 더함), 내려꽂히는 쪽 (1 아래마다 옆으로).
@export var stab_swing: float = 1.2
@export var stab_kick: float = 0.09
@export var stab_lift: float = 150.0
@export var stab_lift_body: float = 1.5
@export var stab_lean: float = 0.75
## 꽂히는 순간 바늘에 도는 금빛과 그 시간 (초), 바닥에 눕는 그림자의 길이 (바늘의 몫).
@export var stab_gold: Color = Color(1.0, 0.8, 0.36)
@export var stab_gold_time: float = 0.22
@export var stab_shadow: float = 0.6
## 꽂힌 뒤 몸 위로 보이는 시간 (초), 꽂힌 자리의 돌·금 크기 (px), 흔들림, 짧은 멎음 (초).
@export var stab_over: float = 0.24
@export var stab_land: float = 240.0
@export var stab_shake: float = 0.5
@export var stab_stop: float = 0.08
## 닿은 뒤 멈칫하고 더 박히는 거리 (px)와 그 시간 (초).
@export var stab_dig: float = 22.0
@export var stab_dig_time: float = 0.05
## 꽂히는 순간 둘레 졸병이 멎는 반경 (px)과 시간 (초). 대장·중장은 멎지 않는다.
@export var stop_reach: float = 340.0
@export var stop_time: float = 0.8

static var _d: SundialFormData


static func get_default() -> SundialFormData:
	if _d == null:
		_d = load(PATH) as SundialFormData
	return _d
