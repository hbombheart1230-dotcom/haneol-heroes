class_name BossBreakoutData
extends Resource
## 우두머리 빠져나오기 (A, BossBreakout — 메인 12-08 사용자 승인 "우두머리가 영웅 기술을 풀고 나올 수 있어야"):
## 최근 window초 안에 묶인 시간(기절·느려짐·정음진 고리 안)이 need초 쌓이면 붉은 고리 예고 뒤 풀고 튀어 나간다.
## 난이도(0 보통·1 어려움·2 지옥)마다 값, 넘는 단계는 마지막 값. 0 이하 = 그 난이도에선 안 함.

## 묶인 시간을 세는 창(초): 안 묶인 동안은 need/window 빠르기로 줄어든다.
@export var window: float = 5.0
@export var need_by_mode: PackedFloat32Array = PackedFloat32Array([3.0, 2.0, 1.5])
@export var cooldown_by_mode: PackedFloat32Array = PackedFloat32Array([14.0, 9.0, 7.0])
## 이 배보다 느리면 묶인 것으로 셈.
@export var slow_below: float = 0.6
## 붉은 고리 예고 (초) — 짧게.
@export var windup: float = 0.35
## 고리 반지름 = 몸 반지름 × 이 배.
@export var ring_mult: float = 1.8
## 영웅이 고리 안이면 밀기 (px, 초) — 영웅 제어 길(Player.apply_control, 버팀 CcGuard) 그대로, 피해 없음.
@export var push_px: float = 140.0
@export var push_time: float = 0.3
## 영웅 반대쪽으로 튀어 나가는 거리(px)·빠르기.
@export var leap_px: float = 220.0
@export var leap_speed: float = 1100.0
## 빠질 때 대형 하나 부르기 (D, 6초 부르기와 따로) 확률·한 판 최대.
@export var call_chance_by_mode: PackedFloat32Array = PackedFloat32Array([0.0, 0.5, 1.0])
@export var call_max: int = 2


static func at(a: PackedFloat32Array, mode: int) -> float:
	return a[clampi(mode, 0, a.size() - 1)] if not a.is_empty() else 0.0
