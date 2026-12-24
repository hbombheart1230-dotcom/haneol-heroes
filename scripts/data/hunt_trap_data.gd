class_name HuntTrapData
extends Resource
## 이만주 필살 답 '덫으로 꾀어 내닫아 피하기'의 수치 (PilsalTrapAnswer, docs/design/limanju_trap_answer.md 12-23).
## 난이도마다 다른 칸은 0 보통 · 1 어려움 · 2 지옥.

@export_group("때 (초)")
@export var hop_time: float = 0.35
@export var first_aim: PackedFloat32Array = PackedFloat32Array([2.4, 2.2, 2.0])
@export var aim: PackedFloat32Array = PackedFloat32Array([1.4, 1.3, 1.2])
## 도약 (뛸 때 자리가 굳는다) · 떨어진 뒤 쉼 · 덫에 물려 고꾸라지는 시간.
@export var leap_time: float = 0.65
@export var rest: float = 0.35
@export var fall: float = 0.6
@export var leaps: int = 3
## 움찔 (몸만 내밀었다 거둠): 이 번째 노림부터 (0 = 첫째부터, 9 = 없음) · 걸리는 시간 · 내미는 거리(px).
@export var feint_from: PackedInt32Array = PackedInt32Array([9, 1, 0])
@export var feint_time: float = 0.55
@export var feint_px: float = 62.0
@export_group("덫 (px)")
@export var count: int = 3
## 닫힌 가짜 덫 수.
@export var fakes: PackedInt32Array = PackedInt32Array([0, 0, 1])
## 영웅이 덫에서 이만큼 안에 arm초 서 있으면 밝아진다 (뛰는 순간 밝은 덫만 문다).
@export var lure: float = 120.0
@export var arm: float = 0.35
@export var hero_gap: float = 180.0
## 이만주가 노리는 자리에서 떨어진 거리: 붙어 패는 손(몸 + 칼 거리 100, 멀리서 치는 영웅 200 안팎)이 저절로 덫 곁(lure)에 서지 않게.
@export var boss_gap: float = 290.0
@export var apart: float = 190.0
## 영웅이 이만주에게 곧장 가는 길에서 비켜 두는 거리.
@export var lane: float = 150.0
## 이만주가 물러나 노리는 거리 · 영웅에게서 가장 가까운 덫까지 (이보다 멀면 안 됨).
@export var perch: float = 330.0
@export var walk_max: float = 300.0
@export_group("도약 맞음")
@export var leap_r: float = 165.0
## 셋을 다 맞고 마지막 사냥 도약(35%)까지 맞아도 체력의 반 (사용자 12-14 "다 맞으면 50%", 어려움 65·지옥 80은 BossFrame.level_mult).
@export var leap_frac: float = 0.05
@export_group("그림")
@export var jaw_px: float = 68.0
## 덫에서 말뚝까지 사슬 길이.
@export var chain_px: float = 165.0
@export var lift: float = 150.0
@export var frost: Color = Color(0.85, 0.94, 0.98)
@export var path: Color = Color(0.16, 0.3, 0.38)


static func at(a: Variant, mode: int) -> Variant:
	return a[clampi(mode, 0, a.size() - 1)]
