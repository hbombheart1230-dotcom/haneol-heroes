class_name ScratchData
extends Resource
## 긁혀 찢긴 붓 자국 한 줄 (33, ScratchFx): 앞은 눌려 굵고 끝은 몇 갈래로 갈라지는 거친 결. 매끈하게 닫힌 날 꼴이 없다. 잎만 흩날리게도 (결 0).
## 결 세 겹: under(밑에 비껴 깔림) → main → top(바깥 가장자리의 끊긴 선). 색은 알파까지 여기서.

@export_group("결")
## 양끝이 가늘고 가운데가 굵은 한 획 (갈래 없음). 반폭 = head_w × 폭, 잎(leaves)은 획 양끝에서만.
@export var spindle: bool = false
@export var under: Color = Color(0, 0, 0, 0)
@export var under_hairs: int = 0
@export var main: Color = Color(0.05, 0.05, 0.06, 1)
@export var main_hairs: int = 0
@export var top: Color = Color(0, 0, 0, 0)
@export var top_hairs: int = 0
## 결 굵기 px (앞), 앞머리 반폭 (띠 폭의 몫), 휜 깊이 (띠 폭의 몫).
@export var hair_px: float = 5.0
@export var head_w: float = 0.1
@export var bow: float = 0.0
## 이 몫부터 갈라지고, 갈래 수, 갈래가 벌어지는 폭 (띠 폭의 몫).
@export var split: float = 0.5
@export var tines: int = 3
@export var fork: float = 0.16
## 앞머리가 눌려 굵어지는 배율.
@export var press: float = 1.25
## 가장자리 톱니 (반폭의 몫).
@export var ragged: float = 0.45
## 결이 흔들리는 px, 뒤쪽 결이 끊기는 확률.
@export var jitter: float = 2.5
@export var gaps: float = 0.18
@export_group("때 (초)")
@export var draw: float = 0.06
@export var hold: float = 0.18
@export var dry: float = 0.35
@export_group("잎")
@export var leaves: int = 0
@export var leaf: Color = Color(0.3, 0.55, 0.22, 1)
@export var leaf_px: float = 18.0
@export var leaf_fly: float = 120.0
@export var leaf_life: float = 0.6


func life() -> float:
	return maxf(draw + hold + dry, leaf_life if leaves > 0 else 0.0)
