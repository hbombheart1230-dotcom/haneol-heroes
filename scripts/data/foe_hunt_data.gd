class_name FoeHuntData
extends Resource
## 적장 사냥의 수치 (data/runs/foe_hunt.tres). 적의 수치·기술은 전장 것 그대로 — 여기는 칸 짜임·회복·경험치만.

## 정예 칸: 전장 마지막 물결에서 가져오는 졸병 수, 정예 수 (모자라면 되풀이해 최소를 채운다).
@export var grunts: int = 12
@export var elites_min: int = 2
@export var elites_max: int = 3
## 칸을 깰 때마다 채우는 체력 (최대 체력의 몫).
@export_range(0.0, 1.0, 0.01) var heal: float = 0.2
## 전장 차례마다 처치 경험치에 곱하는 값: 물결이 여섯에서 둘로 줄어든 만큼 (모자라면 마지막 값).
@export var xp_scale: PackedFloat32Array = PackedFloat32Array([5.0, 2.0, 2.0])
## 전체판이 아니면 앞에서부터 이만큼의 전장만 (전장 하나 = 칸 셋).
@export var free_stages: int = 1
## 전장을 넘어갈 때 먹이 덮이고 걷히는 시간(초).
@export var cover_time: float = 0.45
@export var uncover_time: float = 0.6
@export var title_time: float = 2.0
## 칸 이름 (전장마다 이 차례).
@export var step_names: PackedStringArray = PackedStringArray(["정예", "중장", "대장"])


func xp_of(stage_index: int) -> float:
	return xp_scale[clampi(stage_index, 0, xp_scale.size() - 1)] if not xp_scale.is_empty() else 1.0
