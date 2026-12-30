class_name BossDrawPool
extends Resource
## 우두머리 무작위 기술 뽑기 묶음 (BossFeelData.draw_pool, BossDraw): 판 시작 때 판 씨앗으로 draws개를 뽑아 그 판 내내 쓴다.
## 난이도마다 뽑을 수 draws_by_level (보통 0 = 지금 그대로, 어려움 1, 지옥 2): 난이도는 BossDraw.level_of(판 설정).
## 공정함: 처음 쓸 때 이름 외침(인장 글) + 예고 +first_windup_extra초, 제어는 max_control개까지, 금지 짝은 함께 안 뽑는다.
## docs/research/boss_skills_cc_and_random.md 2·3.1장.

@export var skills: Array[EnemyAttackData] = []
## 난이도 단계(0 보통·1 어려움·2 지옥)마다 뽑을 수. 넘는 단계는 마지막 값.
@export var draws_by_level: PackedInt32Array = PackedInt32Array([0, 1, 2])
## 비어 있지 않으면 고른 난이도(0 보통·1 어려움·2 지옥)마다 뽑을 수 — 똑똑함 단계(draws_by_level) 대신 (와키자카 4 → 5 → 6, 메인 12-13).
@export var draws_by_mode: PackedInt32Array = PackedInt32Array()
## 거짓이면 처음 쓸 때 이름 외침을 띄우지 않는다 (예고 덤은 그대로). 와키자카: 뽑힌 기술 이름은 데이터에만 (메인 결정 7).
@export var announce: bool = true
## 한 판에 제어 꼴(draw_tags에 "control")은 이만큼까지.
@export var max_control: int = 1
## 함께 뽑지 않는 꼴 짝 ("a+b": 두 기술 가운데 하나는 a, 다른 하나는 b를 draw_tags에 가지면 금지). 같은 꼴 둘은 "field+field".
@export var forbidden: PackedStringArray = PackedStringArray(["control+control", "wall+pull", "root+multi", "field+field"])
## 처음 쓸 때 예고를 이만큼(초) 더 길게.
@export var first_windup_extra: float = 0.3
## 지옥 대장: 뽑힌 기술이 이만큼(초) 넘게 안 나오면 앞세운다 (DrawnMoveDue). 0 = 모든 대장의 값 (DrawnMoveDue.WAIT).
@export var due_wait: float = 0.0
