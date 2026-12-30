class_name AxeSplitData
extends Resource
## 도끼가 가른 땅 한 벌 (33, AxeSplitFx): 내려온 쪽으로 맞는 원을 가로지르는 굵은 먹 금 + 잔금, 금 양옆에서만 솟는 돌.
## 판정·피해·예고·때는 그대로 (판정 반지름을 읽기만). 둘째 값 = 4단계(어려움·지옥 대장).

## 금이 원 가운데에서 앞뒤로 뻗는 길이 (날이 닿은 끝 → 맞는 범위 끝), 날 쪽의 반폭 (반지름의 몫). 끝으로 갈수록 가늘다.
@export var reach: float = 1.0
## 갈라진 곁금·돌이 판정 반지름을 넘어도 되는 몫.
@export var over: float = 1.15
@export var wide: float = 0.2
@export var side_cracks: Vector2i = Vector2i(4, 6)
@export var stones: Vector2i = Vector2i(6, 9)
## 4단계: 갈라져 나가는 곁금 하나의 길이 (반지름의 몫), 막판에 한 번 더 벌어지는 때와 폭 배율.
@export var fork: float = 0.8
@export var reopen_at: float = 0.22
@export var reopen_wide: float = 1.45
## 돌 반지름의 작은 것 ~ 큰 것 (판정 반지름의 몫).
@export var stone_r: Vector2 = Vector2(0.08, 0.26)
@export_group("때 (초)")
## 금이 끝까지 가는 때, 돌이 솟기 시작하는 때, 가라앉기 시작하는 때, 사라지는 때.
@export var cut: float = 0.03
@export var rise_at: float = 0.08
@export var settle_at: float = 0.3
@export var life: float = 0.95
## 금 가장자리가 번쩍 들리는 동안, 도끼가 지나간 붓 획이 그어지는 때와 사라지는 때.
@export var flash: float = 0.1
@export var swing_draw: float = 0.04
@export var swing_gone: float = 0.17
@export_group("색")
@export var ink: Color = Color(0.07, 0.04, 0.02)
## 금 가장자리에 들린 흙 (어두운 바닥에서 먹 금이 묻히지 않게).
@export var lip: Color = Color(0.82, 0.58, 0.28, 0.85)
@export var stone_light: Color = Color(0.6, 0.43, 0.23)
@export var stone_mid: Color = Color(0.38, 0.25, 0.12)
@export var stone_rim: Color = Color(0.07, 0.04, 0.02)
## 번쩍 들린 흙, 도끼가 지나간 획 (갈로한의 흙빛).
@export var flash_lip: Color = Color(1.0, 0.84, 0.5)
@export var swing_body: Color = Color(0.5, 0.26, 0.08, 0.95)
@export var swing_edge: Color = Color(0.95, 0.68, 0.32)
## 획의 반폭 (반지름의 몫).
@export var swing_wide: float = 0.22
## 획이 꽂히는 자리: 0 = 날 쪽 끝 (맞는 원의 가장자리), 0.5 = 원 가운데, 1 = 먼 끝 (39: 획이 대장 몸 위에만 있었다). 획이 시작하는 높이 (반지름의 몫).
@export_range(0.0, 1.0) var swing_in: float = 0.0
@export var swing_high: float = 1.6
## 획이 옆에서 비스듬히 들어오는 만큼 (반지름의 몫): 곧게 내려오면 영웅 몸 뒤에 묻힌다. 0 = 곧게.
@export var swing_side: float = 0.0
## 획이 가장 굵은 자리를 꽂히는 끝 쪽으로 미는 몫 (1 = 가운데).
@export var swing_heavy: float = 1.0
## 돌 밑 그늘: 밝은 흙바닥에 겹쳐도 풀빛이 안 돌게 붉은 갈색.
@export var stone_shadow: Color = Color(0.34, 0.13, 0.03, 0.55)
