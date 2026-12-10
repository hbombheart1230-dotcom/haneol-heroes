class_name MidBossTraitData
extends Resource
## 중간 우두머리 성질 하나 (어려움 1·지옥 2, MidBossTraits가 뽑아 입힌다). 수치 올리기가 아니라 하는 짓이 하나 는다.
## docs/research/boss_skills_cc_and_random.md 3.4. 비어 있는 칸은 건드리지 않는다.

## 머리 위에 띄우는 이름 (한국어).
@export var label: String = ""
## 제어(당기기·밀치기·묶기·느리게)를 거는 성질이면 true: 한 마리에 제어 성질은 하나까지.
@export var control: bool = false

@export_group("이어치기 (근접)")
## 주 공격(이어치기 사슬 끝)에 덧붙는 이어치기 (발 걸기 = 짧은 당기기, 한 발 더 = 돌진).
@export var follow_up: EnemyAttackData
@export var follow_gap: float = 0.3

@export_group("화살 (원거리)")
## 사격 사슬의 마지막 한 발이 맞으면 영웅을 이 배율로 hit_slow_time초 느리게 (1이면 없음, 버팀 CcGuard 따름).
@export var hit_slow: float = 1.0
@export var hit_slow_time: float = 0.0
## 모든 사격을 일제 사격으로 / 물러나며 쏘기 배율 (0이면 그대로).
@export var volley: bool = false
@export var kite_while_aiming: float = 0.0

@export_group("버티기·부르기")
## 비틀거림 막대(EnemyPoise.gauge_max) 배율 (1이면 그대로): 쉽게 넘어지지 않는다.
@export var poise_mult: float = 1.0
## 주기 부르기 간격 배율 (0.5 = 두 배 자주, 1이면 그대로).
@export var summon_every_mult: float = 1.0
## 북 박자 맞춰 일제히 치기 (북잡이, DrumVolley): 북 세 번 뒤 둘레 몹이 한꺼번에 덤빈다. 비면 없음.
@export var drum_volley: DrumVolleyData
