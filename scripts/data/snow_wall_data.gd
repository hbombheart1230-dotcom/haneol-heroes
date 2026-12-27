class_name SnowWallData
extends StrikeFieldData
## 갈라 서는 눈벽 (SnowWall, 33 모용희 필살): 눈보라 벽이 한쪽에서 다른 쪽으로 화면을 쓸고 가며 잔잔한 길만 비켜 간다.

## 눈마루 키 px (작은 것 사이) · 영웅 자리의 가장 큰 것.
@export var crest_px: Vector2 = Vector2(105.0, 235.0)
@export var lead_px: float = 330.0
## 치기 몇 초 전부터 일어서나 · 바람 획이 보이는 초 · 바람 획 길이 px.
## 눈마루가 밀려오는 px · 바람 위쪽이 영웅 자리보다 먼저 일어서는 가장 큰 초 (예고를 안 가리게 짧게).
@export var push_px: float = 70.0
@export var early: float = 0.07
@export var rise: float = 0.16
@export var wind: float = 0.7
@export var gust_px: float = 230.0


func shader() -> Shader:
	return SnowWall.SHADER


func make() -> StrikeField:
	return SnowWall.new()
