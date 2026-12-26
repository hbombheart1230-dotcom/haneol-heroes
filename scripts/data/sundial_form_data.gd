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
## 그늘 획의 두께만큼 뒤까지 맞는 각 (라디안): 획에 막 밟힌 적도 맞는다.
@export var turn_band: float = 0.3
@export var turn_px: float = 92.0
@export var turn_bend: float = 0.34
@export var turn_trails: int = 4
@export var turn_gap: float = 0.13
@export var shade_color: Color = Color(0.17, 0.11, 0.06, 0.82)
## 그늘의 뒤쪽 진하기 몫 (앞은 짙고 뒤는 풀린다), 앞 가장자리 금빛 마른 붓 결의 굵기 (그늘 굵기의 배).
@export var turn_soft: float = 0.3
@export var edge_px: float = 0.24
@export var edge_color: Color = Color(1.0, 0.84, 0.36, 1.0)
## 닿은 졸병이 느려지는 정도와 시간 (초), 제자리에서 젖혀지는 크기, 흔들림. 대장·중장은 맞지 않는다 (떼의 몫, 메인 12-26).
@export var turn_slow: float = 0.35
@export var turn_slow_time: float = 1.2
@export var turn_flinch: float = 1.35
@export var turn_shake: float = 0.06
@export_group("멎은 바늘 (몰아치기)")
## 그림자가 돌아 적을 가리키기까지, 멎어 있는 시간, 금빛 획이 꽂히는 시간, 걷히는 시간 (초).
@export var stab_rise: float = 0.28
@export var stab_hold: float = 0.12
@export var stab_fall: float = 0.08
@export var stab_stay: float = 0.3
## 닿기 이만큼 전에 자리를 정함 (초), 그 자리에서 맞는 반경 (px, 몸 반지름은 따로).
@export var stab_lock: float = 0.1
@export var stab_hit: float = 60.0
## 그림자가 도는 각, 멎으며 되튀는 각 (라디안), 그림자 굵기, 가장 짧은 길이 (px).
@export var stab_swing: float = 2.8
@export var stab_kick: float = 0.09
@export var stab_shade_px: float = 92.0
@export var stab_least: float = 330.0
## 금빛 획이 떠나는 거리 (발밑에서 바깥으로 px), 몸 위로 보이는 시간 (초), 꽂힌 자리의 돌·금 크기 (px).
@export var stab_from: float = 420.0
@export var stab_over: float = 0.05
@export var stab_land: float = 200.0
@export var stab_shake: float = 0.5
## 꽂히는 금빛 획의 굵기 (px): 성좌진의 흰 붓빛과 갈리게 가늘고 금빛으로.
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
