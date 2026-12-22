class_name BossSpeedData
extends Resource
## 대장 빠르기 한 단계 (12-17 사용자 '전체 대장 대상으로 보통 빠르게 아주 빠르게', BossSpeed가 판 시작에 모든 우두머리 사본에 건다).
## 걷기·쫓기, 공격 예고, 회복, 쉬는 틈을 곱한다. 예고는 읽기 바닥(read_floor, 몫 피해 수는 chain_floor) 밑으로 줄이지 않고 원래보다 늘이지 않는다.
## 필살(큰 박자)·불러낸 졸개 수는 건드리지 않는다. 이름(resource_name)이 시험 화면에 보인다.

## 이름 (normal / fast / vfast).
@export var id: StringName = &""
## 걷기·쫓기 속도 배율.
@export var move_mult: float = 1.0
## 공격 예고 배율 (1 = 그대로).
@export var windup_mult: float = 1.0
## 공격 뒤 회복 배율.
@export var recovery_mult: float = 1.0
## 공격 사이 쉬는 시간(쿨타임) 배율.
@export var gap_mult: float = 1.0
## 빗나간 회복(miss_recovery, 헛친 돌진 빈틈 = 때릴 틈) 배율. 음수면 recovery_mult와 같게 (12-22 광폭 몰아치기: 쉼은 줄여도 헛친 빈틈은 지킨다).
@export var miss_mult: float = -1.0
## 예고 바닥 (초): 맨 공격 / 몫 피해(frame_hp_frac) 수. 우두머리 틀(BossFrameData)이 있으면 그 read_min_windup·chain_min_tell을 쓴다.
@export var read_floor: float = 0.45
@export var chain_floor: float = 0.45


## 그대로인가 (보통).
func plain() -> bool:
	return is_equal_approx(move_mult, 1.0) and is_equal_approx(windup_mult, 1.0) \
		and is_equal_approx(recovery_mult, 1.0) and is_equal_approx(gap_mult, 1.0) and (miss_mult < 0.0 or is_equal_approx(miss_mult, 1.0))
