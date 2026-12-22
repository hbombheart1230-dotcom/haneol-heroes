class_name SurvivalPlan
extends Resource
## 끝없는 싸움 진행표 (영웅 하나, SurvivalData.plans): 그 영웅 장(章)의 졸병 표 + 분마다 칸(SurvivalStep) + 새 상황 재료.
## 새 상황 셋 (2분마다, 메인 12-22 '졸병만으로 6분이 지루하지 않게'):
##   2:00 줄 선 사수 (LINE)       — 그 장의 원거리 대형(formation)이 화면 가장자리에 줄을 선다. 답: 옆으로 돌아 줄 끝부터 끊기.
##   4:00 휩쓸기 → 포위 (SWEEP_RING) — 한쪽 벽이 쓸고 지나간 뒤 ring_delay초에 둘레를 싼다. 답: 벽은 옆으로 비키고, 고리는 닫히기 전에 내닫기로 뚫기.
##   6:00 양쪽 떼 (TWIN_SWARM)     — 빠르고 작은 떼가 마주 보는 두 쪽에서 한꺼번에. 답: 두 떼 사이로 빠지지 말고 한쪽을 먼저 쓸기.
##   6:00 뒤: repeat_every초마다 셋을 차례로, 1분마다 똑똑함 +1 (smarts_max까지). 체력·공격력 배율은 그대로.

@export var hero_id: StringName = &""
@export var spawn_table: Array[EnemyData] = []
## LINE 상황의 원거리 대형 (그 장의 것).
@export var formation: FormationData
@export var steps: Array[SurvivalStep] = []
## 휩쓸기 뒤 포위까지 (초).
@export var ring_delay: float = 6.0
## 마지막 칸 뒤 상황 간격 (초)과 똑똑함 오름.
@export var repeat_every: float = 30.0
@export var smarts_per_min: int = 1
@export var smarts_max: int = 4


func step_index(t: float) -> int:
	var i := 0
	for k in steps.size():
		if steps[k].at <= t:
			i = k
	return i
