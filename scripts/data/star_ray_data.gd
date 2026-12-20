class_name StarRayData
extends Resource
## 성좌진 별 터짐 코드 소품 (방법 2, 12-17): 한 장 별 그림을 늘이는 대신 붓 빛살이 뻗고 끊겨 날아가며,
## 별 부스러기가 사방으로 흩어져 반짝인다. 별마다 각도·길이가 달라 일곱 별이 복사본처럼 보이지 않는다. 수치는 여기, 그리기는 StarRayFx.

## 12-20 사용자: 스위치 '성좌진 코드 빛살'을 새로로 접음 (그림 별 대신 늘 코드 빛살 + 부스러기).
@export var rays: int = 6
## 성좌진 별자리 별 하나 맞음의 빛살 반지름 (그림 별 decal_size 315 = 지름, 반쯤).
@export var impact_radius: float = 155.0
## 빛살 길이 = 반지름 × 이 범위 (짧은 것·긴 것 섞음).
@export var len_k: Vector2 = Vector2(0.5, 1.25)
## 빛살마다 길이·굵기 몫을 이것~1 사이에서 고른다 (고른 바큇살이 아니라 붓 조각처럼).
@export var minor_k: float = 0.55
@export var angle_jitter_deg: float = 24.0
## 굵은 주 빛살 수 (Codex 12-17 2차 '한눈에 별 맞음으로 안 읽힘': 2~3개를 넓고 짧고 진하게, 나머지는 곁 조각).
@export var primary: int = 3
@export var primary_width_k: float = 2.4
@export var primary_len_k: Vector2 = Vector2(0.6, 0.8)
## 곁 빛살 굵기 몫.
@export var minor_width_k: float = 0.6
## 주 빛살은 이만큼 밝게 (가운데 대비).
@export var primary_light: float = 0.3
@export var width_px: float = 40.0
## 빛살이 끝까지 뻗는 시간 (빠른 시작 · 끝 살짝 넘침). 사임당식(12-20 세종): 0.24초 칠함 곡선 1-(1-k)², 넘침 없음.
@export var grow: float = 0.09
## 사임당식 (12-20 세종 사임당식): 켜면 빛살이 붓처럼 그어진다 — 칠함 곡선, 먹 밑칠이 앞서 달리고 색 → 빛 차례,
## 다 그은 순간 가장 진하고 hold초 머문 뒤 꼬리(안쪽 끝)부터 마름, 굵기·길이 1.0 → brush_grow.
@export var brush: bool = false
@export var hold: float = 0.0
@export var brush_grow: float = 1.35
## 먹 밑칠이 색보다 먼저 그어지는 몫 (0.75 = 먹은 grow × 0.75초에 다 그어짐).
@export var ink_lead: float = 0.75
## 다 뻗은 뒤 안쪽 끝이 바깥으로 물러나 빛살이 떨어져 날아가는 시간 (가운데가 비며 밑의 적이 보인다).
@export var break_time: float = 0.32
## 떨어져 날아가며 더 나가는 몫 (반지름 ×).
@export var drift_k: float = 0.35
@export var ray_color: Color = Color(0.98, 0.76, 0.32, 1.0)
## 빛살 밑 먹 그림자 (붓 결): 빛살보다 조금 넓고 옅게 먼저 깔린다.
@export var ink_color: Color = Color(0.08, 0.06, 0.05, 0.75)
@export var ink_width_k: float = 1.5
@export_group("별 부스러기")
@export var sparks: int = 7
@export var spark_speed: Vector2 = Vector2(260, 520)
## 매 초 이만큼 줄어드는 속도 몫 (감속, 위에서 본 바닥이라 중력 없음).
@export var spark_damping: float = 4.5
@export var spark_size: Vector2 = Vector2(14, 26)
@export var spark_life: Vector2 = Vector2(0.35, 0.6)
## 반짝임 빠르기 (번/초).
@export var twinkle_hz: float = 14.0
@export var spark_color: Color = Color(1.0, 0.94, 0.7, 1.0)
