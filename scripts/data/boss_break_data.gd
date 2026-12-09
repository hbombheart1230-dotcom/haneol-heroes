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
## 무력화가 아닐 때 받는 체력 피해 배율 (갑옷). 1 = 끔. 레이드 1안 시험 (사용자 12-09 "무력화가 아니어도 피가 쭉쭉 빠진다").
@export var armor_mult: float = 1.0
## 무력화 한 번에 깎일 수 있는 체력 (최대 체력 비율). 넘으면 갑옷이 곧장 돌아온다 (센 영웅이 한 번에 녹이지 않게). 0 = 상한 없음.
@export var break_hp_cap: float = 0.0
@export_group("무력화 체크 (C안 시험, BossBreakCheck)")
## 큰 박자 앞 기 모으기 (초). 0 = 끔 (지금 규칙).
@export var check_time: float = 0.0
## 체크 동안 받는 체력 피해 배율.
@export var check_armor: float = 0.4
## 체크 동안 게이지 깎기 배율.
@export var check_chip_k: float = 1.0
## 체크를 못 깨면 그 큰 박자 사슬이 주는 피해 배율.
@export var check_fail_mult: float = 1.5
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

@export_group("떨쳐내기 (BossShake, 사용자 12-08 '보스가 아예 캔슬')")
## 무력화가 아닌 우두머리는 몸에 걸린 영웅 기술(정음진 글자 고리·풀벌레)을 이만큼(초) 뒤 떨쳐낸다 — 그 그림과 효과가 사라진다.
## 0보다 작으면 끔. 무력화 동안은 다 먹는다.
@export var shake_delay: float = 0.25
## 떨쳐낸 기술 하나마다 깎는 무력화 게이지 (게이지 크기 비율) — 깨져도 쓸모가 남게.
@export var shake_chip: float = 0.06
## 글자 고리가 우두머리 몸 가운데서 (몸 반경 + 고리 반경 × 이 값) 안이면 우두머리에 걸린 것으로 본다 (따라다니는 고리는 늘).
@export var shake_ring_k: float = 0.5
