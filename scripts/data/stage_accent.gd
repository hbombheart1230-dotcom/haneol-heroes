class_name StageAccent
extends Resource
## 기술 모습 3·4단계에서 본 그림 둘레에 더 얹는 그림 한 가지 (SkillStageLook의 한 줄).
## 자리는 본 그림 가운데에서 points × 기준 반경 (기준 반경 = 본 그림을 맞춘 판정 반경, 모르면 SkillStageLook.base_radius).
## 그리기는 본 그림과 같은 길(Feedback.vfx_burst → VfxDecals): 새 셰이더 없음, 그림은 게임에 있는 조각.

enum Dir { KEEP, OUT }

## 이 단계부터 나온다 (SkillGrowthData.stage_of: 3 = 1.3배·컷인 단계, 4 = 맨 위).
@export var from_stage: int = 3
## 이 단계까지만 나온다 (-1 = 끝까지). 다음 단계 그림으로 바뀌게 (반격 울돌목 '단계당 하나', 사용자 12-14 '나').
@export var to_stage: int = -1
## 얹을 그림 (그림 하나짜리 SkillVfxData, data/vfx/stage_look/). 이 그림에는 stage_look을 달지 않는다.
@export var vfx: SkillVfxData
## 놓을 자리 (기준 반경 배수, y는 아래가 +). 자리마다 하나씩.
@export var points: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
## 그림을 맞출 반경 = 기준 반경 × size_k (그림 지름은 SkillVfxData.fitted_size).
@export var size_k: float = 0.5
## 본 그림 뒤 이 초에 첫 자리, 다음 자리는 step초씩 늦게 (차례로 솟음·내리침).
@export var delay: float = 0.0
@export var step: float = 0.0
## 그림 방향: KEEP = 본 그림 방향 그대로, OUT = 가운데에서 그 자리 쪽 (물마루·번개 띠가 바깥으로).
@export var dir_mode: Dir = Dir.KEEP
## 이 초 안에 다시 터지면 건너뛴다 (낙뢰처럼 본 그림이 한 번에 여러 번 터지는 기술, 0 = 늘).
@export var min_gap: float = 0.0
## 스위치 '여러 장 효과'가 새로면 빠진다 (같은 자리 같은 때 여러 장 그림이 같은 일을 해 겹만 늘 때, 12-18 무리 끊김).
@export var flipbook_replaces: bool = false


func on_at(stage: int) -> bool:
	return stage >= from_stage and (to_stage < 0 or stage <= to_stage) and not (flipbook_replaces and FlipbookSwitch.is_on())
