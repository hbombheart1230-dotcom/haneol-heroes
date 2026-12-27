class_name WaveFrontData
extends StrikeFieldData
## 밀려가는 물마루 하나 (WaveFront, 33): 끊기지 않는 물결 하나가 밀려와 말려 넘어가고 물이 빠진다. 구루시마 필살.

## 물마루 키 px (말린 마루의 폭이 이것의 0.9배) · 뒤에 이어지는 물몸의 가장 짧은 길이 px (화면이 넓으면 끝까지 는다) · 튀는 물방울 수.
@export var height: float = 150.0
@export var trail: float = 300.0
@export var drops: int = 26
## 물마루 줄의 느린 굽이 px · 둥근 마루 하나하나의 깊이 px.
@export var rough: Vector2 = Vector2(40.0, 26.0)
## 물몸에 이는 너울 사이 px.
@export var swell: float = 130.0
## 나아가는 빠르기 px/초 · 치기 몇 초 전부터 보이나 (0 = 치는 순간 태어난다).
@export var speed: float = 2400.0
@export var lead: float = 0.26


func shader() -> Shader:
	return WaveFront.SHADER


func make() -> StrikeField:
	return WaveFront.new()
