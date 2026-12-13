class_name StageSmartsData
extends Resource
## 전장마다 적이 더 똑똑해지는 값 (광개토 G안, 사용자 12-13): 영웅이 쉬워진 몫을 적의 판단으로 받는다 (적 체력·피해는 그대로).
## 공통 EnemyAIData는 그대로 두고 이 전장(StageTheme.smarts)에서만 덮는다. StageSmarts가 판 시작에 지금 값으로 쥔다.

## 근접 적 동시 공격 수 (EnemyAIData.max_melee_tokens 대신 — 공통 4, 0 이하면 공통 값).
@export var melee_tokens: int = 0
## 거리 유지형(궁수) 자리 거리에 더하는 px: 영웅이 다가오면 더 일찍 물러서며 쏜다 (쏘는 거리 trigger_range 420 안에서).
@export var ranged_keep_add: float = 0.0

@export_group("되찾는 틈 노리기")
## 이 난이도부터 (0 보통·1 어려움·2 지옥, -1 끔): 영웅이 맞아 되찾을 몫을 쥐고 있으면 둘레 정예가 쉬는 시간을 줄이고 끼어든다.
## 예고(windup)는 그대로 — 읽히는 공격만 빨리 온다.
@export var hunt_from: int = -1
## 노리는 정예까지 거리(px).
@export var hunt_radius: float = 420.0
## 쉬는 시간을 이 초로 줄인다 (EnemyAttack.hurry).
@export var hunt_wait: float = 0.5
