class_name RiderFxData
extends Resource
## 말 탄 중장의 말발굽·돌진 한 벌 (35, RiderFx·RiderPose): 발굽이 닿는 틀마다 땅이 뒤로 튀고, 돌진은 몸을 낮춘 숨 → 한 번에 내달림 → 버티며 섬.
## 그림만 — 판정·때·거리는 EnemyAttackData 그대로.

@export var palette: FlowPaletteData
@export_group("발굽")
## 튀는 흙의 길이 px, 크기 배율.
@export var kick_px: Vector2 = Vector2(44, 66)
@export var kick_big: Vector2 = Vector2(1.4, 2.0)
## 발이 몸 가운데에서 앞뒤로 떨어진 px (앞발 +, 뒷발 −)와 옆으로 벌어진 px.
@export var hoof_at: Vector2 = Vector2(58, -44)
@export var hoof_side: float = 30.0
## 그림에서 발이 몸 자리보다 아래인 px.
@export var hoof_down: float = 12.0
## 달리기 동작 한 바퀴의 걸음 수와, 한 걸음 안에서 앞발·뒷발이 땅을 차는 때 (0~1, 뼈대로 잰 값).
@export var strides: int = 2
@export var beats: Vector2 = Vector2(0.43, 0.76)
@export_group("돌진")
## 길과 버틴 자리는 말이 내는 것이라 판정 폭을 이만큼(px)까지만 따른다: 협공 몰이(FoePairs, 폭 200)에서 터짐이 화면을 덮던 것.
@export var wide_max: float = 100.0
## 갈린 길의 반 너비 (판정 폭의 몫)와 흙의 크기 배율.
@export var plough_half: float = 0.5
@export var plough_big: float = 0.55
## 양옆으로 밀린 낮은 눈의 너비 배율.
@export var bank: float = 0.45
## 멈춘 자리에서 땅이 답함 (반지름 = 판정 폭 × stop_k).
@export var stop: BossHitData
@export var stop_k: float = 1.7
## 그 자리는 몸에서 가던 쪽으로 이만큼 앞 (버틴 앞발).
@export var stop_px: float = 66.0
@export var shake: Vector2 = Vector2(0.1, 0.2)
## 달리기 동작 한 바퀴의 몫 (0~1, 구운 시트 길이로 늘려도 같은 자세): 몸을 모은 자세 · 박차는 발 · 앞발이 닿음 · 버티고 선 자세.
@export var pose: Vector4 = Vector4(0.231, 0.411, 0.677, 0.771)
## 멈춘 뒤 버티는 초.
@export var brake: float = 0.5
## 예고 동안 앞발로 땅 긁기 (37): 횟수, 발을 내미는 폭 (한 바퀴의 몫), 긁는 때 (예고 진행 0~1 — 뒤쪽 끝부터는 멎는다).
@export var paws: int = 2
@export var paw_swing: float = 0.1
@export var paw_span: Vector2 = Vector2(0.24, 0.875)
