class_name BossBreakData
extends Resource
## 우두머리 무력화 (BossBreak, 사용자 12-08 '로스트아크 레이드 느낌'): 우두머리는 평소 묶임·끌림·느려짐·가둠·기절에 면역이고,
## 그 기술들과 4타·기술 타격이 무력화 게이지를 깎는다. 0이 되면 break_time초 무력화 (쓰러짐, 큰 피해 창, 그동안만 묶임이 먹음).
## 게이지는 시간이 지나면 다시 찬다. 졸병·정예에게는 기술 효과가 그대로 (우두머리에게만 무력화 몫으로 바뀜).
## 게이지 크기는 EnemyPoise.gauge_max (최대 체력 × EnemyAIData.boss_stagger_frac)를 그대로 쓴다.

@export var enabled: bool = true
## 무력화 시간 (초, 쓰러짐).
@export var break_time: float = 3.0
## 무력화 동안 받는 피해 배율.
@export var break_damage_mult: float = 1.3
## 무력화 뒤 다음 게이지 크기 배율 (EnemyAIData.boss_stagger_growth 대신).
@export var growth: float = 1.3
## 게이지가 다시 차는 빠르기 (게이지 크기 비율/초). 깎인 것이 이만큼씩 돌아온다.
@export var regen_per_sec: float = 0.04
## 마지막으로 깎인 뒤 이만큼(초)은 다시 차지 않는다.
@export var regen_delay: float = 2.0
## 무력화가 끝난 뒤 이만큼(초)은 게이지가 깎이지 않는다 (연달아 무력화 막기, 메인 12-08 '보스는 세게').
@export var lock_after: float = 0.0

@export_group("깎는 몫 (게이지 크기 비율)")
## 기절·붙잡기 1초당.
@export var stun_per_sec: float = 0.14
## 느려짐 1초당 (느려짐 세기 1 - factor를 곱함).
@export var slow_per_sec: float = 0.08
## 피해 1당 깎는 양 (게이지 단위 = 체력과 같음). 평타도 조금은 깎는다.
@export var damage_k: float = 0.5
## 4타(강타)·기술(4번 기 모으기 포함) 타격은 피해 몫에 이 배율을 더 곱한다.
@export var heavy_mult: float = 2.5
