class_name BambooReapData
extends Resource
## 잘리는 대숲 (30 죽림공 대숲 낫질, BambooReapFx): 예고 때 둘레에 가는 대가 솟아 서고, 낫날이 지난 대부터 벤 자리가 번쩍인 뒤
## 한 박자 늦게 윗동이 빗금을 따라 미끄러져 넘어간다. 그림일 뿐 막아 주지 않는다 (숨는 대는 필살 답의 굵은 대숲).
@export var stem_tex: Texture2D
## 그림에서 대 한 줄기의 자리 (px): 마디 둘이 든 되풀이되는 토막.
@export var stem_rect := Rect2(172, 252, 76, 194)
@export var tint := Color(1.12, 1.1, 0.86, 1)
@export var palette: FlowPaletteData
@export_group("서는 꼴")
@export var count: int = 12
## 대가 서는 자리 (판정 반지름의 몫): 가까운 줄, 먼 줄.
@export var ring := Vector2(0.62, 0.9)
## 굵기의 반 (px, 그루마다 이 사이). 필살의 대숲은 빽빽한 다발, 이것은 한 그루씩 띄엄띄엄.
@export var half_px := Vector2(8.5, 11.0)
@export var tall := Vector2(130.0, 215.0)
## 위로 갈수록 가늘어지는 몫.
@export var taper: float = 0.4
## 그림을 색표로 물들이는 몫 (남는 것은 결의 밝기).
@export var dull: float = 0.92
## 벤 자리의 높이 (px, 밑에서)와 빗금의 기울기.
@export var cut_px: float = 44.0
@export var slope: float = 1.1
@export var leaf_px: float = 40.0
## 닿을 때 이는 흙먼지 (진하기 = 알파).
@export var dust := Color(0.66, 0.6, 0.46, 0.5)
@export_group("시간 (초)")
@export var rise: float = 0.2
## 낫이 지난 뒤 멈춘 듯한 한 박자.
@export var beat: float = 0.13
@export var slide: float = 0.12
@export var fall: float = 0.27
## 닿고 한 번 튀는 초, 그 뒤 옅어지는 초.
@export var rest: float = 0.07
@export var fade: float = 0.15
@export var stump: float = 0.75
@export var leaves_time: float = 1.15
@export_group("")
@export var slide_px: float = 15.0


## 치고 나서 마지막 잎이 사라질 때까지 (draw = 낫이 도는 초).
func life(draw: float) -> float:
	return draw + maxf(beat + maxf(slide + fall + rest + fade + 0.2, leaves_time), stump + 0.2)
