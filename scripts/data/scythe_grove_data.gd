class_name ScytheGroveData
extends StrikeFieldData
## 엇갈린 낫 두 줄에 베이는 대숲 (ScytheGrove, 33 죽림공 필살): 굳으면 두 줄을 따라 대가 솟고, 칠 때 첫 낫이, 한 박자 뒤 둘째 낫이 훑으며 차례로 벤다.

@export var stem_tex: Texture2D
## 그림에서 대 한 줄기의 되풀이 토막 (px, BambooReapData와 같은 자리).
@export var stem_rect := Rect2(172, 252, 76, 194)
## 줄마다 대의 수 · 키 px · 굵기의 반 px (굵은 것 몇, 가는 것 여럿).
@export var stalks: int = 14
@export var tall: Vector2 = Vector2(105.0, 320.0)
@export var half_px: Vector2 = Vector2(8.0, 23.0)
## 줄마다 흩날리는 잎 · 잎의 길이 px.
@export var leaves: int = 42
@export var leaf_px: float = 44.0
## 낫이 지나는 빠르기 px/초 · 첫 낫이 앞서는 초 · 둘째가 늦는 초.
@export var sweep: float = 9000.0
@export var lead: float = 0.05
@export var next: float = 0.13
## 낫 자국의 굵기 px.
@export var cut_px: float = 124.0


func shader() -> Shader:
	return ScytheGrove.SHADER


func make() -> StrikeField:
	return ScytheGrove.new()
