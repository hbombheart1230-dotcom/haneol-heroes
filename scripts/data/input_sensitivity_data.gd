class_name InputSensitivityData
extends Resource
## 설정 "내닫기 감도"·"기 모으기 시작" 세 단계 값 (InputSensitivity가 읽는다, 사용자 12-16).
## 단계 차례는 0 = 둔감, 1 = 보통 (지금까지의 값), 2 = 민감.

## 단계 글 (화면, Loc.t로 옮긴다).
@export var labels: PackedStringArray = PackedStringArray(["둔감", "보통", "민감"])
## 처음 값·시뮬·봇이 쓰는 단계 (보통).
@export var normal_step: int = 1
## 내닫기 감도: TouchMoveInput의 튕김 거리·속도 기준(멈춤·이동 중·연속·다시 잡기·모으며 조준, 바깥 거리까지)에 곱한다.
## 판정 창·급가속 배수·연속 각도·간격·이동 0 거리는 그대로.
@export var flick_scale: PackedFloat32Array = PackedFloat32Array([1.25, 1.0, 0.8])
## 기 모으기 시작: 영웅 기술 묶음(SkillKit)의 손짓 모으기 시작 시간(gesture_hold_threshold·gesture_mash_hold_threshold)에 더하는 초.
## 기술 단추 모으기 시작·다 모으는 시간은 그대로.
@export var hold_offset: PackedFloat32Array = PackedFloat32Array([0.10, 0.0, -0.10])
