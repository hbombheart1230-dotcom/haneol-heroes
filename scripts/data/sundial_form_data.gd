class_name SundialFormData
extends Resource
## 해시계 변형 둘의 수치 (32): 도는 그늘(SundialTurnFx) · 멎은 바늘(SundialStabFx). 피해 비율은 SundialSkill (패가 켠다).

const PATH := "res://data/vfx/sundial_forms.tres"

## 마지막 바퀴가 끝난 뒤 시작까지 (초): 판이 깨져 흩어질 때.
@export var wait: float = 0.05
@export_group("도는 그늘 (쓸어버리기)")
## 한 바퀴 도는 시간, 처음 뻗는 시간, 다 돌고 걷히는 시간 (초).
@export var turn_time: float = 0.62
@export var turn_grow: float = 0.1
@export var turn_fade: float = 0.2
## 그늘의 끝 (px), 굵기 (px), 끝이 뒤로 휘는 각 (라디안), 뒤에 끌리는 마른 붓결의 수와 사이 각.
@export var turn_reach: float = 340.0
@export var turn_px: float = 92.0
@export var turn_bend: float = 0.34
@export var turn_trails: int = 4
@export var turn_gap: float = 0.13
@export var shade_color: Color = Color(0.17, 0.11, 0.06, 0.82)
@export var edge_color: Color = Color(1.0, 0.84, 0.36, 1.0)
## 닿은 졸병이 느려지는 정도와 시간 (초), 제자리에서 젖혀지는 크기, 대장에게 들어가는 몫, 흔들림.
@export var turn_slow: float = 0.35
@export var turn_slow_time: float = 1.2
@export var turn_flinch: float = 1.35
@export var turn_boss: float = 0.15
@export var turn_shake: float = 0.06
@export_group("멎은 바늘 (몰아치기)")
## 바늘이 판 가운데서 적 머리 위로 떠오르는 시간, 멎어 있는 시간, 내리꽂히는 시간, 꽂힌 채 남는 시간 (초).
@export var stab_rise: float = 0.28
@export var stab_hold: float = 0.16
@export var stab_fall: float = 0.08
@export var stab_stay: float = 0.22
## 닿기 이만큼 전에 자리를 정함 (초), 그 자리에서 맞는 반경 (px, 몸 반지름은 따로).
@export var stab_lock: float = 0.1
@export var stab_hit: float = 60.0
## 바늘 길이 (px), 떠 있는 높이 (적 키 위 px), 꽂힌 자리의 돌·금 크기 (px).
@export var stab_px: float = 330.0
@export var stab_lift: float = 25.0
@export var stab_land: float = 200.0
@export var stab_shake: float = 0.5
## 떨어지는 바늘 뒤로 끌리는 금빛 붓 자취의 굵기 (px). 성좌진의 흰 붓빛과 갈리게 가늘고 금빛으로, 바늘 뒤에.
@export var stab_light_px: float = 46.0
@export var stab_stop: float = 0.05  ## 꽂히는 순간의 짧은 멎음 (초)
## 꽂히는 순간 둘레 졸병이 멎는 반경 (px)과 시간 (초). 대장·중장은 멎지 않는다.
@export var stop_reach: float = 340.0
@export var stop_time: float = 0.8

static var _d: SundialFormData


static func get_default() -> SundialFormData:
	if _d == null:
		_d = load(PATH) as SundialFormData
	return _d
