class_name StepFxData
extends Resource
## 발밑 흔적 (전장마다 그 바닥에 맞게, StageTheme.step_fx, PlayerGroundFx):
## 걸음마다 아주 작은 먼지 (달리기 동작 박자에 맞춰 왼발·오른발), 내닫기 출발·도착 때 조금 큰 먼지.
## F3 (사용자: "이동 때 발에 흙먼지 같은 게 전혀 없고"). 화면이 북적여도 예고를 가리지 않게 작게.

## 걸음 먼지 (한 발에 한 번), 내닫기 출발·도착 먼지.
@export var step_vfx: SkillVfxData
@export var dash_vfx: SkillVfxData
## 이 빠르기 몫(걷기 속도 / 최고 속도)보다 느리면 걸음 먼지 없음.
@export var min_speed: float = 0.45
## 발 자리: 몸 가운데에서 아래로 (몸 반지름 배율), 좌우로 벌림(px).
@export var foot_down: float = 0.8
@export var foot_side: float = 9.0
## 달리기 한 바퀴에 디딤 수 (왼발·오른발).
@export var steps_per_cycle: int = 2
