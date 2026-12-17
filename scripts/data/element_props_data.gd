class_name ElementPropsData
extends Resource
## 방법 2 원소 소품 (BossElementData.props): 붓 그림 조각(눈 덩이·바위·잎·벌…)이 입자로 따로 튀고 떨어진다 + 고운 가루.
## 무리마다 CPUParticles2D 하나 = 그리기 호출 1 (같은 아틀라스). 조각 그림은 Codex image_gen (기본 도형 금지).

## 조각 그림 아틀라스 (hframes × vframes 칸, 입자마다 아무 칸 하나).
@export var art: Texture2D
@export var hframes: int = 2
@export var vframes: int = 2
## 큰 조각: 수 · 크기(칸 긴 변 px, 최소~최대) · 빠르기 · 위로 솟는 몫(펼침 각도, 0 = 사방 고르게) · 중력 · 수명 · 돎(도/초).
@export var count: int = 14
@export var size_px: Vector2 = Vector2(40.0, 90.0)
@export var speed: Vector2 = Vector2(260.0, 520.0)
@export_range(0.0, 180.0) var spread_deg: float = 80.0
@export var gravity: float = 900.0
@export var life: float = 1.1
@export var spin: float = 180.0
## 고운 가루 (같은 그림을 작게, 느리게, 오래): 0이면 없음.
@export var powder_count: int = 40
@export var powder_size_px: Vector2 = Vector2(10.0, 24.0)
@export var powder_speed: Vector2 = Vector2(60.0, 240.0)
@export var powder_gravity: float = 120.0
@export var powder_life: float = 1.5
## 처음 퍼지는 고리 반지름 = 판정 반지름 × 이 값.
@export var ring_k: float = 0.35
@export var color: Color = Color(1, 1, 1, 1)
@export var z_index: int = 4


## 다 사라지는 데 걸리는 초 (풀림 시각).
func span() -> float:
	return maxf(life, powder_life if powder_count > 0 else 0.0)
