class_name AuraStrokeSet
extends Resource
## 거인 기운 붓 획 한 벌 (GiantAuraData의 B 몸·바닥, A 광폭, C 가장자리): 사임당식 한 획 = 칠해지고(on) → 머물고 → 마른다(dry).
## 길이·굵기·빠르기는 몸 크기 단위(unit = 몸 반지름 × 그림 배율, 거인이 커지면 같이)의 배수. C 가장자리는 화면 짧은 변의 배수.

## STRIP = 지나온 길을 따라 휘는 띠 (불 혀·눈보라 붓결, 양끝이 붓끝처럼 가늘게 빠짐), WASH = 옅은 번짐 (찬 기운·연기).
enum Shape { STRIP, WASH }
@export var shape: Shape = Shape.STRIP
## 흔들림: 나아가는 쪽의 옆으로 (× unit / 초)·빠르기 (초당 바퀴). 불 혀가 휘어 오르게.
@export var sway: float = 0.0
@export var sway_hz: float = 1.2

## 그린 획 그림 (12-21 적장 그림 규칙: Codex image_gen 회색 명도 띠, +x = 굵은 머리 → 바늘 끝). 있으면 STRIP을 이 그림으로 입힌다:
## 굵기는 그림이 주고(띠 폭 = width), 색은 ink(어두운 곳) → core 쪽으로 칠해지며 물들고, 마름은 그림 끝(가는 쪽)부터 잘린다.
@export var painted: Texture2D

## 끊어 찍기 (눈·얼음, 적장 그림 규칙 12-21): 0이면 한 획, n이면 띠를 n토막으로 끊어 찍는다 (토막마다 굵은 머리 → 가는 꼬리).
@export var dashes: int = 0
## 토막 사이 빈 몫 (0~1).
@export var dash_gap: float = 0.35
## 불똥 점 (불, 적장 그림 규칙: 그을음 한 획 + 불똥 3~5점): 획 끝 둘레에 찍는 수·색·크기 (× unit)·흩어짐 (× unit).
@export var sparks: int = 0
@export var spark: Color = Color(1.0, 0.75, 0.35, 0.9)
@export var spark_size: float = 0.04
@export var spark_spread: float = 0.12

## 한 묶음이 다 켜졌을 때 초당 나는 획 수, 한꺼번에 있는 최대 수.
@export var rate: float = 6.0
@export var max_count: int = 24
## 한 획의 삶 (초)과 그 중 칠해지는 몫·마르는 몫 (0~1).
@export var life: float = 1.4
@export var on_frac: float = 0.25
@export var dry_frac: float = 0.45
## 획 길이·굵기 (× unit). STRIP은 지나온 길 길이 (칠해지며 0에서 자란다), WASH는 번짐 지름.
@export var length: float = 0.5
@export var width: float = 0.16
## 나는 자리 흩어짐 (× unit).
@export var jitter: float = 0.15
## 나아가는 빠르기 (× unit / 초)·방향 흩어짐 (라디안). 획은 나아가는 쪽이 붓끝.
@export var speed: Vector2 = Vector2(0.0, -0.6)
@export var spread: float = 0.3
## 바깥 먹색, 안쪽 빛 색 (알파 0이면 안쪽 없음)과 안쪽 굵기 몫.
@export var ink: Color = Color(0.1, 0.06, 0.05, 0.7)
@export var core: Color = Color(0, 0, 0, 0)
@export var core_width: float = 0.45
