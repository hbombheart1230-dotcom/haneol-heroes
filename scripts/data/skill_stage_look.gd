class_name SkillStageLook
extends Resource
## 기술 모습 3·4단계에서 모양이 달라지는 안 (영웅마다 한 파일, data/feel/stage_look/<영웅>.tres).
## 지금 3·4단계는 크기·겹만 커진다. 이 파일이 안 가·나 두 묶음을 들고, pick 칸 하나로 고른다 (OFF = 지금 그대로).
## 본 그림(SkillVfxData.stage_look으로 이 파일을 단 그림)이 터질 때 StageLookFx가 고른 묶음의 그림을 얹는다.
## 안 내용: build/plan/skill_stage34_options.gif, 고르기는 사용자 (아침 결정 4번, 2026-12-02).

enum Pick { OFF, A, B }

## 쓸 안. OFF = 얹지 않음 (기본, 게임은 지금 그대로).
@export var pick: Pick = Pick.OFF
## 본 그림이 판정 반경을 모르고 터질 때(fit_radius 0) 쓸 기준 반경(px).
@export var base_radius: float = 150.0
## 안 가 · 안 나: 단계마다 얹는 그림 (StageAccent.from_stage로 3·4단계를 나눈다, 4단계는 3단계 것도 함께).
@export var a: Array[StageAccent] = []
@export var b: Array[StageAccent] = []
## 고른 안이 켜졌을 때 bolt_dim_stage 단계부터 본 기술의 번개 줄기(SkillVfxData.bolt_*) 진하기 (1 = 그대로).
## 광개토 4단계: 갈라진 땅의 틈빛이 보이게 금빛 번개를 흐리게 (사용자 결정 2026-12-02).
@export_range(0.0, 1.0) var bolt_alpha: float = 1.0
@export var bolt_dim_stage: int = 4


## 이 단계에서 번개 줄기 진하기 배율.
func bolt_alpha_at(stage: int) -> float:
	return bolt_alpha if pick != Pick.OFF and stage >= bolt_dim_stage else 1.0


## 고른 안의 그림 묶음 (OFF면 빈 배열).
func chosen() -> Array[StageAccent]:
	match pick:
		Pick.A:
			return a
		Pick.B:
			return b
	return []


## 이 단계에서 나올 그림 (고른 안 중 from_stage 이하).
func active(stage: int) -> Array[StageAccent]:
	var out: Array[StageAccent] = []
	for acc in chosen():
		if acc and acc.vfx and stage >= acc.from_stage:
			out.append(acc)
	return out
