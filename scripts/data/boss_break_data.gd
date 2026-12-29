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

@export_group("떨쳐내기 (BossShake, 사용자 12-08 '보스가 아예 캔슬')")
## 무력화가 아닌 우두머리는 몸에 걸린 영웅 기술(정음진 글자 고리·풀벌레)을 이만큼(초) 뒤 떨쳐낸다 — 그 그림과 효과가 사라진다.
## 0보다 작으면 끔. 무력화 동안은 다 먹는다.
@export var shake_delay: float = 0.25
## 옆 적에게 걸린 고리를 중장(대장 아닌 우두머리급)도 shake_delay초 뒤부터 안 맞는 난이도 (0 보통 · 1 어려움 · 2 지옥부터). 대장은 늘. 보통 중장은 끝까지 맞는다 (36처럼).
@export var side_ring_mid_from: int = 1
## 떨쳐낸 기술 하나마다 깎는 무력화 게이지 (게이지 크기 비율) — 깨져도 쓸모가 남게.
@export var shake_chip: float = 0.06
## 글자 고리가 우두머리 몸 가운데서 (몸 반경 + 고리 반경 × 이 값) 안이면 우두머리에 걸린 것으로 본다 (따라다니는 고리는 늘).
@export var shake_ring_k: float = 0.5
## 떨쳐내기의 화면 흔들림·소리·진동은 대장마다 이 간격(초)에 한 번 (0 = 매번). 고리 부서짐·게이지·몸짓은 매번.
@export var shake_feel_gap: float = 2.0
