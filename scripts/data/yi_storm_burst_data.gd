class_name YiStormBurstData
extends Resource
## 칼바람 환영검기 값 (YiStormBurst, 사용자 01-02 승인): 세 묶음으로 몰아치는 박자 + 막타 빼고 몸짓·잔상·검기를 빨리 그리고 빨리 거둔다.
## BladeStormLook.burst가 비면 예전 박자 그대로. 외줄기(긴 칼바람)에는 안 쓴다.

@export_group("박자")
## 모은 만큼 칼 수 x~y (첫 칼·막타 넣고), 칼질 총 시간 배율 (다 모으면 1.1초 → 1.0초). 총 피해는 BladeStormSkill.cuts로 셈한 그대로.
@export var cuts: Vector2i = Vector2i(10, 22)
@export var time_k: float = 0.90909
## 잔 칼·초승달을 세 묶음으로 나누는 몫, 묶음마다 칼 간격 배율 (갈수록 빠르게).
@export var cut_share: PackedFloat32Array = PackedFloat32Array([5, 7, 9])
@export var row_share: PackedFloat32Array = PackedFloat32Array([2, 3, 4])
@export var gap_k: PackedFloat32Array = PackedFloat32Array([1.16, 1.0, 0.92])
## 묶음 사이 쉼, 막타 앞 쉼: 막타 때에 대한 몫.
@export var rest: float = 0.0778
@export var last_rest: float = 0.1222
## 졸병이 쉼보다 이만큼 더 묶인다 (초).
@export var hold_more: float = 0.04
## 모은 칸(한 칸·두 칸·다 모음)마다 초승달 수. 많이 장은 잔 칼 셋마다 하나 더.
@export var rows: PackedInt32Array = PackedInt32Array([4, 6, 9])
@export_group("검기")
## 한 획을 긋는 초, 또렷이 머무는 초, 마르는 초.
@export var draw: float = 0.05
@export var hold: float = 0.02
@export var dry: float = 0.09
## 검기마다 반대쪽에서 뒤따르는 환영 획 (그림만): 늦는 초, 비껴 도는 각(도), 크기 배율 (맞는 부채 안).
@export var echo_late: float = 0.045
@export var echo_deg: float = 15.0
@export var echo_k: float = 0.84
@export_group("몸짓")
## 다 모았을 때 몸 휘두름 수 (많이 장은 잔 칼 둘마다 하나 더), 휘두름 사이 가장 짧은 초 (덜 모으면 이만큼은 남게 수를 줄인다), 동작 빠르기 배율.
@export var swings: int = 7
@export var step_min: float = 0.06
@export var speed: float = 2.2
## 잔상·옮겨 간 붓 자국·칼끝 먹 띠가 남는 초.
@export var ghost_life: float = 0.16
@export var streak_time: float = 0.096
@export var trail_life: float = 0.09
## 남은 그림자가 막타 획이 돌기 앞서 자세를 잡는 초 (그 전까지는 계속 벤다).
@export var shadow_wind: float = 0.05
