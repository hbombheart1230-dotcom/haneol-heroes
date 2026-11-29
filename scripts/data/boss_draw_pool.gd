class_name BossDrawPool
extends Resource
## 우두머리 무작위 기술 뽑기 묶음 (BossFeelData.draw_pool, BossDraw): 판 시작 때 판 씨앗으로 draws개를 뽑아 그 판 내내 쓴다.
## 보통 0 (지금 그대로), 어려움 1, 지옥 2 — 난이도(B1)가 BossDraw.apply에 뽑을 수를 넘긴다 (지금은 draws).
## 공정함: 처음 쓸 때 이름 외침(인장 글) + 예고 +first_windup_extra초, 제어는 max_control개까지, 금지 짝은 함께 안 뽑는다.
## docs/research/boss_skills_cc_and_random.md 2·3.1장.

@export var skills: Array[EnemyAttackData] = []
## 뽑을 수 (난이도가 넘기지 않을 때). 0 = 뽑지 않음.
@export var draws: int = 0
## 한 판에 제어 꼴(draw_tags에 "control")은 이만큼까지.
@export var max_control: int = 1
## 함께 뽑지 않는 꼴 짝 ("a+b": 두 기술 가운데 하나는 a, 다른 하나는 b를 draw_tags에 가지면 금지). 같은 꼴 둘은 "field+field".
@export var forbidden: PackedStringArray = ["control+control", "wall+pull", "root+multi", "field+field"]
## 처음 쓸 때 예고를 이만큼(초) 더 길게.
@export var first_windup_extra: float = 0.3
