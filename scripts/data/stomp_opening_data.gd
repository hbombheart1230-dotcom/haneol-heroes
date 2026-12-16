class_name StompOpeningData
extends Resource
## 거인 발 구르기 뒤 빈틈 (12-17 다른 게임 조사 §6·10가지 중 9: '내려찍은 뒤 1.5초 피해 1.5배'): 큰 수를 피한 손에 주는 갚음.
## EnemyAttackData.opening이 있는 공격이 치면 (맞든 빗나가든) time초 동안 받는 피해 × mult (GiantOpening).

@export var time: float = 1.5
@export var mult: float = 1.5
## 열릴 때 머리 위 글자 (먹 글씨, 비면 없음).
@export var label: String = "빈틈"
