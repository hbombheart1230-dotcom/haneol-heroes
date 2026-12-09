class_name BossFrameData
extends Resource
## 보스 틀 (BossFrame, 메인 12-09 "보스 장치마다 할 일 하나"): BossFeelData.frame에 걸면 그 우두머리는 다섯 순간으로만 싸운다.
##   1 평소 공격: 무력화가 아닐 때 받는 체력 피해 × armor. 죽일 수 있는 것은 필살 사슬뿐 (그 밖의 공격은 데이터 피해 그대로).
##   2 필살 (큰 박자): 35초 시계 대신 체력 줄(pilsal_lines)을 처음 넘을 때, 마지막 줄 아래에서는 pilsal_repeat초마다.
##   3 무력화 체크: 필살 앞 check_time초 기 모으기 — 그 안에 게이지를 깨면 필살 취소 + 그로기, 못 깨면 필살이 그대로.
##     체크 밖 무력화는 plain_break_time초 휘청뿐 (피해 배율·잠금 없음).
##   4 막는 상태: 우두머리가 세운 것(spawn_on_strike, 와키자카 군기)이 하나라도 살아 있으면 체력 피해 × guard_mult.
##   5 광폭: frenzy_at에서 한 번, frenzy_invuln초 무적 + 그동안만 부르기, 채우기 없음, 돌아오면 쿨타임·이동 배율 + 밀고 당기기 한 번.
## 비면(null) 지금 규칙 그대로.

@export_group("평소")
## 무력화가 아닐 때 받는 체력 피해 배율.
@export var armor: float = 0.9

@export_group("필살 (큰 박자)")
## 체력 비율이 이 줄들을 처음 넘을 때 필살 (높은 줄부터).
@export var pilsal_lines: PackedFloat32Array = PackedFloat32Array([0.7, 0.35])
## 마지막 줄 아래에서 이 간격(초)마다 다시. 0 이하면 줄에서만.
@export var pilsal_repeat: float = 27.0
## 필살 사슬 한 타 피해 = 영웅 최대 체력 × 이 값.
@export var pilsal_hit_frac: float = 0.5

@export_group("무력화 체크")
## 필살 앞 기 모으기 (초).
@export var check_time: float = 3.0
## 체크 동안 받는 체력 피해 배율.
@export var check_armor: float = 0.4
## 체크 동안 게이지 깎기 배율 (영웅 id → 배율, 없으면 check_k_default).
## 12-09 보통·사람 봇 성공률 목표 65~75%: k 14·20·35·14에서 광개토 40%·세종 85%·순신 85%·사임당 100% → 28·16·27·9.
@export var check_k: Dictionary[StringName, float] = {&"yi_sun_sin": 27.0, &"gwanggaeto": 28.0, &"sejong": 16.0, &"shin_saimdang": 9.0}
@export var check_k_default: float = 20.0
## 체크 안에 깨면 그로기: 기절 groggy_time초, 받는 피해 × groggy_mult, 최대 체력의 groggy_cap만큼 깎이면 일찍 끝.
@export var groggy_time: float = 3.2
@export var groggy_mult: float = 2.75
@export var groggy_cap: float = 0.18
## 체크 밖 무력화 (휘청, 초).
@export var plain_break_time: float = 1.0

@export_group("막는 상태")
## 세운 것이 살아 있는 동안 받는 체력 피해 배율. 1 이상이면 끔.
@export var guard_mult: float = 0.2

@export_group("광폭")
## 체력 비율이 이 값 이하가 되면 한 번.
@export var frenzy_at: float = 0.5
## 무적·부르기 시간 (초).
@export var frenzy_invuln: float = 7.0
## 돌아온 뒤 공격 쿨타임 배율·이동 속도 배율.
@export var frenzy_cooldown_mult: float = 0.85
@export var frenzy_speed_mult: float = 1.15
