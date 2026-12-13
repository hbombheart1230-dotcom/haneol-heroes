class_name SkillBreakData
extends Resource
## 기술 무력화 (메인 12-13, BossFrameData.skill_break): 와키자카 갑옷(armor 0.25)으로 기술 체력 피해는 그대로 약하지만,
## 기술이 맞으면 무력화 게이지는 평타보다 훨씬 크게 깎는다. 배율은 '같은 피해의 평타 한 대가 깎는 몫'(1)에 대한 것으로,
## 지금까지의 4타·기술 배율(BossBreakData.heavy_mult)을 갈아 끼운다. 평타 3타(연계 강타)는 그대로 heavy_mult.
## 기술 번호: 1번 4타 기술(TAP)·2번 내닫기 뒤(DASH)·4번 덜 모은 기 모으기 = mult, 3번 반격 = counter_mult, 4번 다 모음 = full_charge_mult.
## 틀에 이 자원이 없으면(null) 지금 규칙 그대로 (다른 우두머리 불변).

## 끄면 지금 규칙 (시험 스위치 '기술 무력화', 시뮬은 HH_SKILL_BREAK=0 — 둘 다 디버그 빌드만).
@export var enabled: bool = true
## 1·2번 (그리고 덜 모은 4번) 기술 타격의 게이지 배율 (평타 = 1).
@export var mult: float = 3.5
## 3번 반격.
@export var counter_mult: float = 5.0
## 4번 다 모은 기 모으기.
@export var full_charge_mult: float = 5.0

@export_group("그림 (게이지가 뚝 떨어짐)")
## 기술이 게이지를 깎은 자리: 깎인 몫이 한지빛 붓 획으로 남았다가 이 초에 걸쳐 바랜다 (금빛은 무력화 성공만, 빨강은 적 예고만).
@export var flash_time: float = 0.5
## 그 가운데 앞 몫(0~1)은 바래지 않고 또렷이.
@export var flash_hold: float = 0.4
@export var flash_color: Color = Color(0.98, 0.95, 0.86)
## 깎인 끝자리에 찍는 먹 방울 크기 (막대 높이 × 이 값, 0이면 없음).
@export var splat_k: float = 2.2
@export var splat_color: Color = Color(0.07, 0.06, 0.05, 0.85)
## 먹 방울 모양: 기울기(라디안), 세로/가로 비, 바래며 커지는 몫.
@export var splat_angle: float = 0.6
@export var splat_squash: float = 0.8
@export var splat_grow: float = 0.4
## 깎인 몫 붓 획을 겹쳐 그리는 수 (획 그림이 반쯤 비쳐 두 번이면 또렷).
@export var flash_passes: int = 2
## 이보다 작게 깎이면 그림 없음 (게이지 비율).
@export var min_cut: float = 0.02
