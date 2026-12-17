class_name StarRayData
extends Resource
## 성좌진 별 터짐 코드 소품 (방법 2, 12-17 '여러 장 효과' 새로): 한 장 별 그림을 늘이는 대신 붓 빛살이 뻗고 끊겨 날아가며,
## 별 부스러기가 사방으로 흩어져 반짝인다. 별마다 각도·길이가 달라 일곱 별이 복사본처럼 보이지 않는다. 수치는 여기, 그리기는 StarRayFx.

@export var rays: int = 8
## 빛살 길이 = 반지름 × 이 범위 (짧은 것·긴 것 섞음).
@export var len_k: Vector2 = Vector2(0.75, 1.2)
## 짝수 빛살은 이 몫만큼 짧게 (큰 빛살 넷 + 작은 빛살 넷, 별 모양으로 읽힘).
@export var minor_k: float = 0.55
@export var angle_jitter_deg: float = 9.0
@export var width_px: float = 22.0
## 빛살이 끝까지 뻗는 시간 (빠른 시작 · 끝 살짝 넘침).
@export var grow: float = 0.09
## 다 뻗은 뒤 안쪽 끝이 바깥으로 물러나 빛살이 떨어져 날아가는 시간 (가운데가 비며 밑의 적이 보인다).
@export var break_time: float = 0.32
## 떨어져 날아가며 더 나가는 몫 (반지름 ×).
@export var drift_k: float = 0.35
@export var ray_color: Color = Color(1.0, 0.86, 0.45, 1.0)
## 빛살 밑 먹 그림자 (붓 결): 빛살보다 조금 넓고 옅게 먼저 깔린다.
@export var ink_color: Color = Color(0.08, 0.06, 0.05, 0.55)
@export var ink_width_k: float = 1.5
@export_group("별 부스러기")
@export var sparks: int = 10
@export var spark_speed: Vector2 = Vector2(260, 520)
## 매 초 이만큼 줄어드는 속도 몫 (감속, 위에서 본 바닥이라 중력 없음).
@export var spark_damping: float = 4.5
@export var spark_size: Vector2 = Vector2(14, 26)
@export var spark_life: Vector2 = Vector2(0.35, 0.6)
## 반짝임 빠르기 (번/초).
@export var twinkle_hz: float = 14.0
@export var spark_color: Color = Color(1.0, 0.94, 0.7, 1.0)
