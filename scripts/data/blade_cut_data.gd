class_name BladeCutData
extends Resource
## 낫·칼이 벤 자국 한 획 (29, BladeCutFx + shaders/blade_cut): 그림 없이 엔진이 긋는다. 띠(EnemyAttackData.swept)를 따라 휜 날 하나.
@export var palette: FlowPaletteData
@export_group("시간 (초)")
## 한쪽 끝 → 다른 끝.
@export var draw: float = 0.08
@export var hold: float = 0.05
## 꼬리부터 마르는 초.
@export var dry: float = 0.38
## 맞는 칸에 이미 그어진 몫.
@export var start_k: float = 0.35
@export_group("꼴")
## 날이 휜 정도, 획 깊이 (띠 폭의 몫), 밝은 날 선 굵기 (px).
@export var bow: float = 0.55
@export var depth: float = 0.62
@export var edge_px: float = 6.0
@export_group("잘린 풀잎")
@export var leaves: int = 5
@export var leaf_px: float = 13.0
@export var leaf_fly: float = 110.0
@export var leaf_life: float = 0.6


func life() -> float:
	return maxf(draw + hold + dry, leaf_life + draw if leaves > 0 else 0.0)
