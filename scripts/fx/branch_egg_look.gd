class_name BranchEggLook
extends Resource
## 알 낳기 그림 수치만 (BranchEggLayer가 그린다, 동작 BranchRuleEgg와 나눔). 작은 먹 알 — 깨기 직전 흔들림. 몸 아래 바닥 층.

@export var tex: Texture2D
@export var color: Color = Color(0.1, 0.08, 0.12, 0.7)
@export var size: Vector2 = Vector2(14, 18)
## 깨기 직전 이 비율부터 좌우로 흔들림 (라디안 폭).
@export var wobble_from: float = 0.6
@export var wobble: float = 0.35
