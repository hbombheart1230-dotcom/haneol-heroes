class_name WaveFrontData
extends StrikeFieldData
## 밀려가는 물마루 하나 (WaveFront, 33): 끊기지 않는 물결 하나가 일어서 나아가다 말려 부서진다. 곧은 것(구루시마 필살)과 부채꼴(오이당 배 튕기기).

## 물마루 키 px · 뒤에 끌리는 물거품 길이 px · 튀는 물방울 수.
@export var height: float = 150.0
@export var trail: float = 300.0
@export var drops: int = 26
## 물마루가 앞뒤로 들쭉날쭉한 px · 키가 혀로 갈라지는 몫 0~1.
@export var rough: Vector2 = Vector2(80.0, 0.2)
## 나아가는 빠르기 px/초 · 치기 몇 초 전부터 보이나 (0 = 치는 순간 태어난다) · 처음 자리 px (부채꼴: 몸에서).
@export var speed: float = 2400.0
@export var lead: float = 0.26
@export var from_px: float = 0.0
## 부채꼴이면 온 각도 (0 = 곧은 물마루).
@export var fan_degrees: float = 0.0


func shader() -> Shader:
	return WaveFront.SHADER


func make() -> StrikeField:
	return WaveFront.new()
