class_name SurvivalStep
extends Resource
## 끝없는 싸움 진행표 한 칸 (SurvivalPlan.steps, docs/design/survival_modes.md 3절): at초부터 다음 칸까지.
## 화면 상한은 값 하나(SurvivalData.cap, 폰 재기로 정함)에 cap_scale을 곱한다 — 재기 뒤 상한만 바꾸면 표 전체가 따라간다.

enum Event { NONE, LINE, SWEEP_RING, TWIN_SWARM }

@export var at: float = 0.0
## 이 칸의 화면 상한 = ceil(SurvivalData.cap × cap_scale).
@export_range(0.1, 1.0) var cap_scale: float = 1.0
## 졸병 표(SurvivalPlan.spawn_table) 가중치. 0이면 아직 안 나온다. 비면 앞 칸 그대로.
@export var weights: PackedFloat32Array = PackedFloat32Array()
## 새로 서는 졸병의 똑똑함 단계 덤 (Enemy.difficulty_level에 더함 — 성질·대형 판단). 수치는 올리지 않는다.
@export var smarts_add: int = 0
## 칸 끝 숨 고르기 (초): 다음 칸 시작 전 이만큼 새 졸병을 세우지 않는다 (줄은 그대로).
@export var breather: float = 0.0
## 이 칸이 열릴 때 오는 새 상황 (SurvivalDirector).
@export var event: Event = Event.NONE
