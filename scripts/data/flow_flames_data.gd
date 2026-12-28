class_name FlowFlamesData
extends Resource
## 땅 위 낮은 불길 (12-23, FlowFlames): 장판(GroundPatchData.flame)이 남는 동안 탄다. 색은 쓸기·터짐과 같은 벌.

@export var palette: FlowPaletteData
## 불줄기마다 (가운데에서 위아래 자리 -1~1, 기울기 °) — 줄기는 판정 원의 현이라 두 끝이 판정 끝.
@export var rows: PackedVector2Array = PackedVector2Array([Vector2(-0.5, 9), Vector2(0.06, -7), Vector2(0.6, 4)])
## 0보다 크면 rows 대신 이만큼의 짧은 불을 판정 원 안에 흩어 놓는다 (37: 긴 세 줄은 자로 그은 줄로 보였다). 바깥 것들은 판정 끝에 닿는다.
@export var spots: int = 0
@export var height: float = 40.0
@export var rise: float = 0.5
@export var fade: float = 0.8
@export var speed: float = 1.0
@export var glow_a: float = 0.2
