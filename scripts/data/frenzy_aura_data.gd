class_name FrenzyAuraData
extends Resource
## 광폭 기운 (사용자 12-23 "그림 같은 거 말고 기나 오라 같은 걸로", "간지를 잊지 말라고"): 몸 뒤에서 크고 거세게 솟는 원소 기운. 그림 낱장 없이 셰이더만 (FrenzyAuraFx).
## 원소색이 몸, 먹은 가는 테만. 몸·얼굴 색은 덮지 않는다. 빨강 채움(예고)·보라·싸우는 영웅의 기술 색 안 됨.

@export_group("색")
@export var ink: Color = Color(0.12, 0.07, 0.04, 0.9)
@export var deep: Color = Color(0.6, 0.27, 0.06)
@export var main: Color = Color(0.97, 0.44, 0.1)
@export var light: Color = Color(1.0, 0.8, 0.42)
@export var strength: float = 1.0
## 튀는 불티 (0 = 없음).
@export var sparks: float = 0.0

@export_group("꼴")
## 기운 칸 = 그려진 몸 너비·키 × 이 값.
@export var size: Vector2 = Vector2(3.3, 1.85)
## 위로 흐르는 빠르기, 옆으로 쏠림(바람), 결 촘촘함.
@export var flow: float = 1.0
@export var lean: float = 0.0
@export var streak: float = 1.6
## 혀: 1 = 핥는 혀 (불꽃·물살 꼴), 0에 가까우면 위로 스러지는 가는 기운 줄기.
@export_range(0.0, 1.0) var tongue := 1.0
## 무적 껍질이 풀린 뒤 남는 키 (껍질일 때를 1로): 풀리는 순간이 또렷하게.
@export_range(0.3, 1.0) var rest := 0.8
## 광폭이 시작되고 다 차오르기까지 (초).
@export var ramp: float = 0.35
## 발밑에 번지는 원소빛 (0 = 없음, 그리기 호출 하나 더).
@export_range(0.0, 1.0) var floor_glow: float = 0.0

@export_group("무적 껍질")
## 무적(광폭 외침·단계 무적) 동안 두껍게 감쌌다가 풀리는 순간 위로 확 걷히는 시간 (초).
@export var burst_time: float = 0.45
## 무적인 대장을 칠 때 튕겨 나가는 짧은 붓 획: 수·길이 px·사이 (초).
@export var bounce_strokes: int = 3
@export var bounce_px: float = 84.0
@export var bounce_gap: float = 0.08
