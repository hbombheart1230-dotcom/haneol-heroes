class_name StrikeCommitData
extends Resource
## 대장 결정타 (12-14 사용자 "예고를 하고 들어오는 공격이 대장 치고는 너무 굼뜨거나 허접해", EnemyAttackData.commit).
## 예고 길이는 그대로 두고, 예고가 끝난 뒤의 공격 자체를 바꾼다 (BossCommit):
##   가) 빠르고 멀리: 칠 때 몸이 실제로 영웅 쪽으로 내딛고(lunge), 3D 휘두름이 swing_speed배 빠르고, 닿는 거리(reach_mult)·돌진·끌기가 빠르다.
##   나) 둘째 타: 사슬 마지막 타 뒤 짧은 예고 + 빠른 타(extra_hit)를 난이도별 횟수만큼 (내닫기로 피할 수 있게 예고 ≥ 0.35초).
## 피해는 건드리지 않는다 (둘째 타는 제 데이터 피해). 비면(null) 지금 그대로 — 다른 대장 불변. 켜고 끄기는 CommitSwitchData.

@export_group("가) 빠르고 멀리")
## 닿는 거리 배율: 부채꼴·찌르기 반지름, 돌진·끌기 길이 (예고 그림도 같은 크기라 보이는 그대로 맞는다). trigger_range는 그대로.
@export var reach_mult: float = 1.2
## 칠 때 몸이 영웅 쪽으로 실제로 내딛는 거리(px, 부채꼴·찌르기만): 영웅 몸 앞에서 멈춘다 (벽·장애물 앞도). 0 = 제자리.
@export var lunge_px: float = 60.0  # 12-15 반쯤 되돌림 (110 → 60, "예고 보고도 못 피한다")
## 그 내딛기에 걸리는 초.
@export var lunge_time: float = 0.08
## 3D 휘두름(꼭대기 → 맞닿음) 빠르기 배율: 예고 끝(피해 순간)은 그대로, 꼭대기에서 더 버티다 더 빨리 내려친다.
@export var swing_speed: float = 1.35  # 12-15 반쯤 되돌림 (1.8 → 1.35)
## 돌진에 걸리는 시간·끌어오는 시간 배율 (작을수록 빠름).
@export var charge_time_mult: float = 0.6
@export var pull_time_mult: float = 0.6

@export_group("나) 둘째 타")
## 사슬 마지막 타 뒤에 붙는 빠른 타 (짧은 예고). 비면 없음.
@export var extra_hit: EnemyAttackData
## 난이도(0 보통·1 어려움·2 지옥)별 붙는 수 (끝 값이 그 위).
@export var extra_count_by_level: PackedInt32Array = PackedInt32Array([1, 1, 2])
## 난이도별 둘째 타 예고(초). 0.35 밑으로는 BossCommit이 올린다 (내닫기 반응 창).
@export var extra_windup_by_level: PackedFloat32Array = PackedFloat32Array([0.45, 0.4, 0.35])
## 난이도별 앞 타 → 둘째 타 틈(초, 규칙 0.3~0.7초 — BossLevels.MIN_FOLLOW_GAP 아래로 안 내림).
@export var extra_gap_by_level: PackedFloat32Array = PackedFloat32Array([0.35, 0.3, 0.3])


## 난이도별 값 (짧으면 끝 값, 비면 fallback).
static func at_f(arr: PackedFloat32Array, level: int, fallback: float) -> float:
	return arr[clampi(level, 0, arr.size() - 1)] if not arr.is_empty() else fallback


static func at_i(arr: PackedInt32Array, level: int, fallback: int) -> int:
	return arr[clampi(level, 0, arr.size() - 1)] if not arr.is_empty() else fallback
