class_name HuntTrapData
extends Resource
## 이만주 필살 답 '제 덫에 걸리게'의 수치 (PilsalTrapAnswer, docs/design/limanju_trap_answer.md 12-23).
## 난이도마다 다른 칸은 0 보통 · 1 어려움 · 2 지옥.

@export_group("때 (초)")
@export var hop_time: float = 0.35
@export var first_aim: PackedFloat32Array = PackedFloat32Array([2.6, 2.3, 2.1])
@export var aim: PackedFloat32Array = PackedFloat32Array([1.7, 1.5, 1.35])
## 덮칠 자리가 굳은 뒤 도약까지 · 도약 · 헛디딘 뒤 쉼 · 덫에 물려 고꾸라지는 시간.
@export var lock: float = 0.45
@export var leap_time: float = 0.28
@export var rest: float = 0.3
@export var fall: float = 0.6
@export var leaps: int = 3
## 지옥: 헛디디면 이 초 뒤 한 번 더 (0 = 없음).
@export var again: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.7])
@export_group("덫 (px)")
@export var count: int = 3
@export var fakes: PackedInt32Array = PackedInt32Array([0, 1, 1])
## 길이 덫 가운데에서 이만큼 안을 지나고 · 영웅이 덫 뒤 x~y에 · stand초 이어 서 있으면 걸린다.
@export var bite: float = 62.0
@export var behind: Vector2 = Vector2(50.0, 215.0)
@export var stand: float = 0.45
@export var hero_gap: float = 130.0
@export var boss_gap: float = 175.0
@export var apart: float = 190.0
## 이만주가 물러나 노리는 거리 · 영웅이 걸어가 설 수 있어야 하는 거리.
@export var perch: float = 330.0
@export var walk_max: float = 300.0
@export_group("다침")
@export var step_r: float = 40.0
@export var step_frac: float = 0.06
## 걷기 배율 · 초.
@export var step_slow: Vector2 = Vector2(0.55, 1.0)
@export var step_shut: float = 2.0
@export var leap_r: float = 115.0
@export var leap_frac: float = 0.1
@export_group("그림")
@export var jaw_px: float = 56.0
@export var lift: float = 120.0
@export var iron: Color = Color(0.09, 0.13, 0.16)
@export var steel: Color = Color(0.36, 0.47, 0.54)
@export var frost: Color = Color(0.85, 0.94, 0.98)
@export var path: Color = Color(0.16, 0.3, 0.38)


static func at(a: Variant, mode: int) -> Variant:
	return a[clampi(mode, 0, a.size() - 1)]
