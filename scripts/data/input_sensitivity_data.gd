class_name InputSensitivityData
extends Resource
## 설정 "내닫기 감도"·"기 모으기 시작" 단계 값 (InputSensitivity가 읽는다, 사용자 12-16).
## 단계 차례는 0 = 둔감, 1 = 보통 (지금까지의 값), 2 = 민감, 3 = 아주 민감 (20.8 뒤 사용자 요청).
## 설정 화면은 누를 때마다 다음 차례로 돈다: 보통 → 민감 → 아주 민감 → 둔감. 저장 값(차례 번호)은 예전 것도 그대로 맞다.

## 단계 글 (화면, Loc.t로 옮긴다).
@export var labels: PackedStringArray = PackedStringArray(["둔감", "보통", "민감", "아주 민감"])
## 처음 값·시뮬·봇이 쓰는 단계 (보통).
@export var normal_step: int = 1
## 내닫기 감도 (멈춤): TouchMoveInput의 멈췄다 튕기기 거리·속도 기준에 곱한다.
## 판정 창·급가속 배수·연속 각도·간격·이동 0 거리는 그대로.
@export var flick_scale: PackedFloat32Array = PackedFloat32Array([1.25, 1.0, 0.8, 0.65])
## 내닫기 감도 (그 밖): 이동 중·꺾어 잇기·다시 잡기·모으며 조준 기준(조준 바깥 거리까지)에 곱한다.
## 아주 민감도 민감과 같은 0.8: 멈춤만 더 낮춰서, 걷다 꺾기·대시 뒤 다시 잡아 걷기가 대시로 새는 일이 민감보다 늘지 않게.
@export var move_scale: PackedFloat32Array = PackedFloat32Array([1.25, 1.0, 0.8, 0.8])
## 멈췄다 튕기기 속도 기준의 배수 (시작점부터 잰 빠르기): 아주 민감은 거리만 0.65, 속도는 0.9 — 천천히 미는 손가락이 내닫지 않게 (손맛 연구 12-23).
@export var rest_speed_scale: PackedFloat32Array = PackedFloat32Array([1.25, 1.0, 0.8, 0.9])
## 다시 잡아 튕기기 속도 기준의 배수: 아주 민감만 1.0 (내닫고 다시 잡아 걷기가 내닫기로 새지 않게). 음수면 예전 (move_scale, 창 평균).
@export var regrip_speed_scale: PackedFloat32Array = PackedFloat32Array([-1.0, -1.0, -1.0, 1.0])
## 기 모으기 시작: 영웅 기술 묶음(SkillKit)의 손짓 모으기 시작 시간(gesture_hold_threshold·gesture_mash_hold_threshold)에 더하는 초.
## 아주 민감 −0.17 = 0.35·0.55 → 0.18·0.38. 기술 단추 모으기 시작·다 모으는 시간은 그대로.
@export var hold_offset: PackedFloat32Array = PackedFloat32Array([0.10, 0.0, -0.10, -0.17])
