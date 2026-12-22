class_name FrenzyAuraData
extends Resource
## 광폭 기운 (사용자 12-23 "그림 같은 거 말고 기나 오라 같은 걸로"): 몸 뒤에서 크게 일렁이는 원소 기운. 그림 낱장 없이 셰이더·코드 획만 (FrenzyAuraFx).
## 멀리서도 '저놈 화났다'가 먼저 보이게 몸보다 크게. 몸·얼굴 색은 덮지 않는다 (몸 그림 뒤). 빨강(예고)·보라 안 됨.

enum Method { RISE, STRAND, GROUND }

## 만드는 법: 몸 뒤에서 피어오르는 기운 · 발밑에서 솟는 붓 가닥 · 바닥 빛 웅덩이와 일렁이는 공기.
@export var method: Method = Method.RISE

@export_group("색")
@export var ink: Color = Color(0.05, 0.045, 0.05, 0.9)
@export var main: Color = Color(0.9, 0.45, 0.1, 0.9)
@export var light: Color = Color(1.0, 0.8, 0.45, 1.0)
## 전체 진하기, 튀는 불티(0 = 없음).
@export var strength: float = 0.9
@export var sparks: float = 0.0

@export_group("꼴")
## 기운 칸 = 그려진 몸 너비·키 × 이 값 (보이는 기운은 이 칸의 6~8할).
@export var size: Vector2 = Vector2(3.0, 1.6)
## 위로 흐르는 빠르기 (칸/초), 옆으로 쏠림(바람), 결 촘촘함.
@export var flow: float = 0.7
@export var lean: float = 0.0
@export var streak: float = 1.6
## 광폭이 시작되고 다 차오르기까지 (초).
@export var ramp: float = 0.6

@export_group("붓 가닥")
@export var strands: int = 16
@export var strand_life: float = 0.7
## 굵기 (몸 너비 몫, 가장 가는·굵은).
@export var strand_width: Vector2 = Vector2(0.1, 0.2)
