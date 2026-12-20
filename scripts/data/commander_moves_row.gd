class_name CommanderMovesRow
extends Resource
## 적장 행동 한 줄 (등급 × 고른 난이도 하나): CommanderMovesData.rows가 [정예 보통·어려움·지옥, 중장 …, 대장 …] 차례로 든다.
## 놓침(miss)은 그 행동을 읽고도 안 하는 몫 (붐빔 놓침은 CommanderBrain 수로 그 위에 더함). 0 쿨·0 몫 = 끔.

@export_group("D 기 모으기 끊기")
@export var d_on: bool = true
@export_range(0.0, 1.0) var d_miss: float = 0.4
## 영웅이 모으는 걸 읽으면 다음 공격 대기를 이 초로 (EnemyAttack.hurry).
@export var d_wait: float = 0.3
## 작은 공격(CommanderKit.SMALL)이 있으면 그것으로 바꿔 시작 (우두머리는 바꾸지 않음).
@export var d_small: bool = false
## 사거리 밖이면 곧장 다가간다 (모으기를 풀면 그만).
@export var d_approach: bool = false

@export_group("A 끝 무렵 피하기")
@export var a_on: bool = false
@export_range(0.0, 1.0) var a_miss: float = 0.5
@export var a_px: float = 120.0
@export var a_cooldown: float = 6.0

@export_group("B 마지막 내닫기 칸 벌주기")
@export var b_on: bool = true
@export_range(0.0, 1.0) var b_miss: float = 0.5
@export var b_wait: float = 0.5
@export var b_small: bool = false

@export_group("C 사거리 끝 지키기")
## 공격 쿨 한 번마다 지킬 몫 (0 = 끔).
@export_range(0.0, 1.0) var c_share: float = 0.0
