class_name ArrowRainData
extends StrikeFieldData
## 쇠 화살 비 (ArrowRain, 33 오시와케 필살): 먼저 살 곳에 성기게, 칠 때 영웅 쪽에 큰 화살 하나와 함께 빽빽하게.

## 화살 길이 px (작은 것 사이) · 영웅이 서 있던 자리의 큰 것 하나와 그 기울기 (rad, 대장 몸에 안 겹치게 비스듬히).
@export var arrow_px: Vector2 = Vector2(92.0, 136.0)
@export var lead_px: float = 330.0
@export var lead_lean: float = 0.42
## 어려움·지옥: 한 겹 더 (몇 초 뒤, 크기 몫, 칸 몇 개에 하나). 겉모습만, 판정은 그대로.
@export var more_late: float = 0.12
@export var more_k: float = 0.85
@export var more_every: int = 2
## 먼저 떨어지는 쪽 화살의 크기 (몫)와 성김 (칸 몇 개에 하나).
@export var first_k: float = 0.78
@export var first_every: int = 2
## 떨어지는 빠르기 px/초 · 비스듬함 (옆으로 가는 몫) · 닿기 몇 초 전부터 보이나.
@export var speed: float = 2700.0
@export var slant: float = 0.3
@export var seen: float = 0.26
## 뒤에 끌리는 붓 획 px (보통 화살).
@export var streak: float = 210.0
## 큰 화살 둘레로 갈라지는 긁힌 줄 수와 길이 px.
@export var cracks: int = 9
@export var crack_px: Vector2 = Vector2(150.0, 330.0)


func shader() -> Shader:
	return ArrowRain.SHADER


func make() -> StrikeField:
	return ArrowRain.new()
