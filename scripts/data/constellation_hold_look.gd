class_name ConstellationHoldLook
extends Resource
## 세종 성좌진 남는 별자리가 짧아도 또렷하게 (사용자 12-08 "남는 별자리가 잘 안 보여"). ConstellationSkill.hold_look, ConstellationHold가 그린다.
## 붓 획·고리만 (FxLayer), 피해·판정 그대로.

## 새 안 (30, 사용자 고르기 전까지 끔): 굵은 획·고리 대신 길이 긴 판으로 갈라져 별빛이 새고 아문다 (ConstellationSeam).
@export var seam: bool = false
## 금빛 선 밑 먹 테두리: 별빛 선 굵기 × ink_k (0이면 없음), 색.
@export var ink_k: float = 0.0
@export var ink_color: Color = Color(0.09, 0.08, 0.1, 0.55)
## 고동마다 박힌 별이 반짝: 별 고리 반경 × twinkle_k로 잠깐(twinkle_time초) 커지는 흰 고리 (0이면 없음).
@export var twinkle_k: float = 0.0
@export var twinkle_time: float = 0.2
## 고동마다 선을 따라 빛이 흐름: 선마다 flow_steps개 짧은 흰 획이 flow_time초 동안 앞 별 → 뒤 별로 (0이면 없음), 굵기 = 별빛 선 × flow_width_k.
@export var flow_steps: int = 0
@export var flow_time: float = 0.24
@export var flow_width_k: float = 0.6
@export var flow_color: Color = Color(1, 0.98, 0.85, 0.95)
