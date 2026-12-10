class_name StepFxData
extends Resource
## 발밑 흔적 (전장마다 그 바닥에 맞게, StageTheme.step_fx, PlayerGroundFx):
## 걸음마다 아주 작은 먼지 (달리기 동작 박자에 맞춰 왼발·오른발), 내닫기 출발·도착 때 조금 큰 먼지.
## F3 (사용자: "이동 때 발에 흙먼지 같은 게 전혀 없고"). 시험판 6 "발걸음에 흙먼지나 느낌이 없음" → 진하게 + 발소리 +
## 출발·멈춤 먼지 (하데스는 디딜 때마다 발자국 불꽃·발소리, hades_move_2026-11-30.md 안 A).

## 걸음 먼지 (한 발에 한 번), 내닫기 출발·도착 먼지.
@export var step_vfx: SkillVfxData
@export var dash_vfx: SkillVfxData
## 출발 먼지 (뒤로)·멈춤 먼지 (앞으로 미끄러짐). 비면 dash_vfx.
@export var start_vfx: SkillVfxData
@export var stop_vfx: SkillVfxData
## 발소리 (Feedback.play 종류, 비면 없음): 왼발·오른발 음높이를 조금 다르게.
@export var step_sfx: StringName = &"step"
@export var step_pitch: Vector2 = Vector2(0.94, 1.06)
## 이 빠르기 몫(걷기 속도 / 최고 속도)보다 느리면 걸음 먼지 없음 (MoveBodyData.min_ratio와 같게 → 몸 떠오름과 박자가 맞는다).
@export var min_speed: float = 0.1
## 발 자리: 몸 가운데에서 아래로 (몸 반지름 배율), 좌우로 벌림(px).
@export var foot_down: float = 0.8
@export var foot_side: float = 9.0
## 걸음 먼지를 발에서 몸 뒤쪽으로 이만큼(px) 밀어 낸다: 발 바로 밑이면 영웅 그림에 가려 안 보인다 (시험판 8 "발먼지 잘 안 보임").
@export var step_back_px: float = 0.0
