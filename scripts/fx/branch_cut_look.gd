class_name BranchCutLook
extends Resource
## 칼자국 그림 수치만 (BranchCutLayer가 그린다). 동작·판정(BranchRuleCut)과 나눠 둬서 효과 쪽이 바꿔 끼울 수 있다 (메인 12-14).
## 붓 그림만, 은빛·먹 — 빨강(적 예고)·금(무력화) 안 씀.

@export var stroke_tex: Texture2D
@export var burst_tex: Texture2D
@export var splat_tex: Texture2D
@export var color: Color = Color(0.84, 0.86, 0.92, 0.7)
@export var shade: Color = Color(0.06, 0.06, 0.09, 0.8)
## 칼자국 한 획 크기 (px)·간격·머리 위 높이 (몸 반경 배수). 줄 폭은 머리 폭 이하 (적 몸을 안 가림, 효과 쪽 12-14). 은빛 0.7 + 먹 외곽.
@export var stroke_size: Vector2 = Vector2(15, 6)
@export var stroke_gap: float = 7.5
@export var row_rise: float = 3.1
## 터짐 (12-20 사용자 '회색 X': 엇갈린 은빛 두 획 → 영웅색 붓 칼획 하나, 사임당식): burst_draw초에 꼬리 → 머리로
## 칠함 곡선(1-(1-k)²) 그어지고 (먹 밑칠이 ink_lead초 먼저 → 영웅색 → 머리 닿는 순간 빛 심), burst_life초 동안 꼬리부터 마름.
## 크기 = 몸 반경 × burst_scale (× 규칙 burst_size는 굵기로), 기울기 burst_angle (라디안).
@export var burst_scale: float = 2.1
@export var burst_rise: float = 1.4
@export var burst_alpha: float = 0.72
@export var shade_pad: float = 1.03
@export var burst_draw: float = 0.24
@export var burst_life: float = 0.32
@export var burst_angle: float = -0.7
@export var burst_color: Color = Color(0.32, 0.55, 0.78, 0.92)
@export var burst_light: Color = Color(0.55, 0.82, 1.0, 0.75)  # 빛 심도 영웅색 쪽 (은빛·흰빛이면 회색 칼로 읽힘, astra 12-20)
## 빛 심: 획 굵기 배율·머리 닿은 뒤 남는 시간 (초).
@export var light_w: float = 0.35
@export var light_time: float = 0.12
@export var ink_lead: float = 0.03
## 이 비율이 지나면 가장자리부터 갉아먹듯 사라진다 (효과 쪽 단계 규칙: 마지막 40%).
@export var erode_from: float = 0.6
## 터짐 먹 튐 알파 (연기 규칙 ≤0.45).
@export var splat_alpha: float = 0.45
## 터짐 먹 튐 지름 상한 px (거인도 같음)·사라질 때까지 초 (사용자 12-22: 몸 위 큰 칼획은 뺐다).
@export var splat_max: float = 90.0
@export var splat_time: float = 0.25
## 칼자국 줄을 그리는 적 상한 (붐비는 싸움의 그리기 비용, 넘으면 쌓이기는 하되 안 그림).
@export var max_drawn: int = 10


## 터짐 전체 시간 (그어짐 + 마름).
func burst_total() -> float:
	return burst_draw + burst_life
