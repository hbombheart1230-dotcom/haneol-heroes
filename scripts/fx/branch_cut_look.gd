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
## 터짐: 두 획이 차례로 (second_delay초 뒤), 크기 = 몸 반경 × burst_scale (× 규칙 burst_size), burst_life초 동안 흐려진다.
@export var burst_scale: float = 2.1
@export var burst_rise: float = 1.4
@export var burst_alpha: float = 0.72
@export var shade_pad: float = 1.03
@export var burst_life: float = 0.32
@export var second_delay: float = 0.06
## 이 비율이 지나면 가장자리부터 갉아먹듯 사라진다 (효과 쪽 단계 규칙: 마지막 40%).
@export var erode_from: float = 0.6
## 터짐 먹 튐 알파 (연기 규칙 ≤0.45).
@export var splat_alpha: float = 0.45
## 칼자국 줄을 그리는 적 상한 (붐비는 싸움의 그리기 비용, 넘으면 쌓이기는 하되 안 그림).
@export var max_drawn: int = 10
