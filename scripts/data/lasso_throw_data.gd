class_name LassoThrowData
extends Resource
## 올가미를 건 채 돌 던지기 (갈로한 필살 답, 33: 사용자 "너무 가만히 있어 원거리를 쓰던"): PilsalLassoThrows가 읽는다.
## 한 번에 하나만 — 앞 돌이 떨어진 뒤에야 다음 예고가 뜬다 (두 예고가 길을 함께 막지 않게).

## 던지는 수 · 떨어진 뒤 다음 예고까지 초 (보통·어려움·지옥).
@export var count_by_mode: PackedInt32Array = PackedInt32Array([2, 3, 4])
@export var gap_by_mode: PackedFloat32Array = PackedFloat32Array([0.9, 0.5, 0.15])
## 걸리고 첫 예고까지 · 예고 초.
@export var first: float = 0.8
@export var tell: float = 0.8
@export var damage: int = 11
## 떨어지는 자리 (붉은 원, BossMark).
@export var mark: BossMarkData
## 영웅이 예고 동안 갈 길의 몫 (1 = 멈추지 않으면 꼭 맞는다) · 가장 멀리 내다보는 px.
@export var lead: float = 0.95
@export var lead_max: float = 300.0
## 떨어지는 자리는 감기는 거리(wrap_min_px)보다 이만큼은 밖.
@export var out_px: float = 40.0
@export_group("몸짓 (BossHeldPose)")
@export var pose: String = "l1_attack"
## 동작의 초: 들기 시작 · 치켜든 때 · 휘두르고 난 때.
@export var pose_from: float = 0.0
@export var pose_up: float = 0.33
@export var pose_out: float = 0.95
@export var swing: float = 0.16
## 밧줄을 확 당기는 몸짓: 동작 · 뻗은 때 → 당긴 때 · 당기는 초 · 버티는 초.
@export var yank_pose: String = "l1_attack2"
@export var yank_from: float = 1.35
@export var yank_to: float = 0.6
@export var yank_time: float = 0.2
@export var yank_hold: float = 0.35
@export_group("돌 그림 (LassoStoneFx)")
@export var tex: Texture2D
@export var tint: Color = Color.WHITE
@export var stone_px: float = 62.0
## 손을 떠나 닿기까지 초 · 뜨는 높이 px · 도는 빠르기 (라디안/초).
@export var fly: float = 0.42
@export var high: float = 90.0
@export var spin: float = 9.0
## 깨진 조각.
@export var bits: FlowBurstData


func count_at(mode: int) -> int:
	return count_by_mode[clampi(mode, 0, count_by_mode.size() - 1)] if count_by_mode.size() > 0 else 0


func gap_at(mode: int) -> float:
	return gap_by_mode[clampi(mode, 0, gap_by_mode.size() - 1)] if gap_by_mode.size() > 0 else 0.5
