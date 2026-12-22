class_name SurvivalData
extends Resource
## 끝없는 싸움 (docs/design/survival_modes.md, 사용자 12-22 승인): 무대(StageTheme.survival)에 넣으면 물결·시간 등장 대신
## 가상 대기줄(SurvivalQueue)에서 졸병을 화면 가장자리 바로 밖에 세운다. 비면 지금 무대 그대로.
## 지금은 폰 재기에 필요한 만큼만 (진행표·기록·고르기 화면은 재기 결과 뒤).

## 화면에 동시에 있는 졸병 최대 (난이도 추가 없음 — 재기로 정한다).
@export var cap: int = 24
## 등장 자리: 보이는 화면(CameraView.settled_rect) 가장자리에서 바깥으로 이 거리(월드 px) 사이.
@export var edge_min: float = 80.0
@export var edge_max: float = 160.0
## 한 물리 틱에 새로 세우는 수 (한 프레임에 여럿을 만들면 폰에서 멈칫 — EnemySpawner.group_spread와 같은 까닭).
@export var spawn_per_tick: int = 2
## 뒤처진 졸병 되돌리기: 보이는 화면에서 바깥으로 (화면 크기 × recall_beyond)보다 멀면 지우고 줄로 (체력 그대로, 처치 아님).
@export var recall: bool = true
@export var recall_beyond: float = 1.0
## 한 틱에 되돌리는 최대 수 (지우기도 한꺼번에 몰리지 않게).
@export var recall_per_tick: int = 3
## 이 모드 경지 굽이 (메인 12-22: 처치 → 경지 → 화력 눈덩이를 끊는다, 6분 ≈ 경지 20·8분 ≈ 25). 없으면 판 기본 (RunConfig.levels).
## 경지 회복도 이 값 (설계: 끝없는 싸움은 회복 없음).
@export var level_rules: LevelRules
## 영웅마다 진행표 (hero_id로 고름, 없으면 첫 것). 비면 무대 졸병 표로 상한 고정 (재기 판).
@export var plans: Array[SurvivalPlan] = []


func plan_for(hero_id: StringName) -> SurvivalPlan:
	for p in plans:
		if p and p.hero_id == hero_id:
			return p
	return plans[0] if not plans.is_empty() else null


## 이 무대에서 나올 수 있는 적 (3D 모델 미리 읽기, StageApply._live_candidates).
func candidates() -> Array:
	var out: Array = []
	for p in plans:
		if p:
			out.append_array(p.spawn_table)
			if p.formation and p.formation.member:
				out.append(p.formation.member)
	return out
