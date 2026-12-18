class_name BrushStrokeData
extends Resource
## 붓획 한 번 (사임당 틀, 12-18 '순신 4타 틀' 사임당식): 부채를 따라 그어지는 획 하나 + 끝 정점 붓 터짐 하나.
## 그어짐(draw) → 머묾(hold) → 마름(dry). 그림은 Codex image_gen (assets/vfx/yi/brush_*.png).

@export_group("획")
@export var body_tex: Texture2D
## 획 띠 폭(px, 단계 배율 size_by_stage 곱).
@export var width_px: float = 70.0
@export var head_tex: Texture2D
@export var head_size: Vector2 = Vector2(150, 100)
## 머리 그림에서 목(획과 잇는 곳)의 가로 비율.
@export var head_neck: float = 0.2
## 부채 반경 대비 획이 지나는 반경.
@export var radius_k: float = 0.78
@export var wobble_px: float = 10.0
## 단계별 굵기 배율 (GrowthStep.k).
@export var size_by_stage: PackedFloat32Array = PackedFloat32Array([1.0, 1.05, 1.1, 1.15, 1.2])
@export var tint: Color = Color(1, 1, 1, 0.95)
## 머묾·마름 (초, 획이 다 그어진 뒤).
@export var hold: float = 0.18
@export var dry: float = 0.3
@export_group("정점 터짐")
@export var splash_tex: Texture2D
@export var splash_size: Vector2 = Vector2(190, 150)
## 그어짐 시간 (사임당 draw_on 0.24와 같은 0.2초대).
@export var splash_draw: float = 0.22
## 나올 때 이미 칠해진 몫 (정점 멈춤 2% 동안 빈 화면이 되지 않게).
@export var splash_start: float = 0.4
@export var splash_hold: float = 0.2
@export var splash_dry: float = 0.35
@export_group("칼질 획 (12-18 사임당 방식 시제품)")
## 0보다 크면 획 굵기가 길이를 따라 변한다: 머리 쪽 이 몫 동안 가늘게 들어와 차오르고 (붓 대기)…
@export var taper_in: float = 0.0
## …꼬리 쪽 이 몫 동안 가늘어진다 (칼이 빠지며 붓 떼기). 끝 굵기 = tail_min.
@export var taper_out: float = 0.0
@export var tail_min: float = 0.25
## 시간에 따른 굵기 배율: 그어지기 시작 swell.x → 판정 순간(그어짐 peak_at 몫) 1 → 마를 때 swell.y. (1, 1) = 그대로.
@export var swell: Vector2 = Vector2(1, 1)
@export var peak_at: float = 0.5
## 판정 순간 먹이 가장 진하다: 진하기 = tint.a × lerp(1 - ink_peak, 1, 정점에 가까운 정도).
@export var ink_peak: float = 0.0
