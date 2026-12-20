class_name AuraStrokeSet
extends Resource
## 거인 기운 붓 획 한 벌 (GiantAuraData의 B 몸·바닥, A 광폭, C 가장자리): 사임당식 한 획 = 칠해지고(on) → 머물고 → 마른다(dry).
## 길이·굵기·빠르기는 몸 크기 단위(unit = 몸 반지름 × 그림 배율, 거인이 커지면 같이)의 배수. C 가장자리는 화면 짧은 변의 배수.

## 한 묶음이 다 켜졌을 때 초당 나는 획 수, 한꺼번에 있는 최대 수.
@export var rate: float = 6.0
@export var max_count: int = 24
## 한 획의 삶 (초)과 그 중 칠해지는 몫·마르는 몫 (0~1).
@export var life: float = 1.4
@export var on_frac: float = 0.25
@export var dry_frac: float = 0.45
## 획 길이·굵기 (× unit). 길이는 칠해지며 0에서 자란다.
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
