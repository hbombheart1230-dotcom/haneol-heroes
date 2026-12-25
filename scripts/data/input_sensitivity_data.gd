class_name InputSensitivityData
extends Resource
## 설정 "내닫기 감도"·"기 모으기 시작" 단계 값 (InputSensitivity가 읽는다, 사용자 12-16).
## 단계 차례는 0 = 둔감, 1 = 보통 (지금까지의 값), 2 = 민감, 3 = 아주 민감, 4 = 가장 민감 (31판, 사용자 12-25).
## 설정 화면은 나란한 다섯 단추 (1~5 = 차례 0~4)를 바로 고른다. 저장 값(차례 번호)은 예전 것도 그대로 맞다 — 다섯째(4)만 새로 더했다.

## 단계 글 (화면, Loc.t로 옮긴다).
@export var labels: PackedStringArray = PackedStringArray(["둔감", "보통", "민감", "아주 민감", "가장 민감"])
## 처음 값·시뮬·봇이 쓰는 단계 (보통).
@export var normal_step: int = 1
## 내닫기 감도 (멈춤): TouchMoveInput의 멈췄다 튕기기 거리·속도 기준에 곱한다.
## 판정 창·급가속 배수·연속 각도·간격·이동 0 거리는 그대로.
@export var flick_scale: PackedFloat32Array = PackedFloat32Array([1.25, 1.0, 0.8, 0.65, 0.65])
## 내닫기 감도 (그 밖): 이동 중·꺾어 잇기·다시 잡기·모으며 조준 기준(조준 바깥 거리까지)에 곱한다.
## 아주 민감도 민감과 같은 0.8: 멈춤만 더 낮춰서, 걷다 꺾기·대시 뒤 다시 잡아 걷기가 대시로 새는 일이 민감보다 늘지 않게.
@export var move_scale: PackedFloat32Array = PackedFloat32Array([1.25, 1.0, 0.8, 0.8, 0.8])
## 천천히 밀기 가려내기 (TouchMoveInput.rest_rise·regrip_rise, px/초²): 거리 기준이 짧은 아주 민감에서만 — 튕김은 그대로 쉽고,
## 천천히 미는 손가락·내닫고 다시 잡아 걷는 손가락이 내닫지 않게 (손맛 연구 12-23). 0이면 끔.
@export var rest_rise: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 13000.0, 10000.0])
@export var regrip_rise: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 13000.0, 13000.0])
## 기 모으기 시작: 영웅 기술 묶음(SkillKit)의 손짓 모으기 시작 시간(gesture_hold_threshold·gesture_mash_hold_threshold)에 더하는 초.
## 아주 민감 −0.17 = 0.35·0.55 → 0.18·0.38, 가장 민감 −0.20 → 0.15·0.35 (단계 사이 0.10·0.10·0.07 다음 0.03). 기술 단추 모으기 시작·다 모으는 시간은 그대로.
## 가장 민감의 천천히 밀기 문턱은 10000 (폴드 다섯 판에서 놓친 튕김을 더 잡음, 3221c514); 다시 잡기는 아주 민감과 같은 13000.
@export var hold_offset: PackedFloat32Array = PackedFloat32Array([0.10, 0.0, -0.10, -0.17, -0.20])
## 0.15인 까닭: 폴드 기록의 제자리 짧은 누름 1,298번에서 모으기로 새는 몫이 0.13초 10.3%, 0.15초 7.9%, 0.18초(아주 민감) 7.5% (31판, 12-25).
## 모으기 시작 시간의 바닥(초): 설정을 더한 뒤에도 이 아래로는 안 내려간다 — 탭이 모으기로 새서 뜻 없이 4번 기술이 나가지 않게
## (예전 말: 너무 짧으면 의도하지 않은 4스킬이 나간다). 가장 민감만 0.12로 올려 두고 나머지는 예전 0.05 그대로.
@export var hold_floor: PackedFloat32Array = PackedFloat32Array([0.05, 0.05, 0.05, 0.05, 0.12])
