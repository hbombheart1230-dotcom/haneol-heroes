class_name BossEvadeData
extends Resource
## 우두머리 회피 내닫기 (C, BossEvade — 메인 12-08 사용자 승인, 어려움·지옥만): 영웅이 seen초 넘게 기술을 모으는 중이면
## (모으기 한 번에 한 번) chance 확률로 옆으로 side_px 비켜 선다. 평타·짧은 기술엔 반응 안 함. 공격이 아니라 붉은 예고 없음.

## 난이도(0 보통·1 어려움·2 지옥)마다 확률·쿨(초). 확률 0 = 안 함.
@export var chance_by_mode: PackedFloat32Array = PackedFloat32Array([0.0, 0.2, 0.35])
@export var cooldown_by_mode: PackedFloat32Array = PackedFloat32Array([0.0, 12.0, 8.0])
@export var seen: float = 0.5
@export var side_px: float = 180.0
@export var speed: float = 1200.0
## 비킬 때 대형 하나 부르기 (D) 확률 — 빠져나오기와 같은 한 판 최대(BossBreakoutData.call_max)를 함께 씀.
@export var call_chance_by_mode: PackedFloat32Array = PackedFloat32Array([0.0, 0.5, 1.0])
