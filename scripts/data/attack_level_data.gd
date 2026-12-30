class_name AttackLevelData
extends Resource
## 간판 기술의 어려움·지옥판 (EnemyAttackData.level_up, BossLevels가 우두머리 데이터 사본에 입힌다).
## 배열 순번 = 난이도 (0 보통, 1 어려움, 2 지옥). 비거나 짧으면 1.0 (그대로). 사용자 2026-12-02:
## "대시는 더 길고, 중력장은 더 크고, 독은 풀고, 무게추는 강력하고 빠르게" — 길이·크기·속도·수만 키운다.
## 예고 시간(windup)은 줄이지 않는다 (예고 보이기는 TellShowData 몫). 봐도 못 피하는 것만 길게 (windup_by_level·leap_lock_by_level, 12-25).
## 피해도 건드리지 않는다 (큰 한 방 BigHitData 몫). 체력도 그대로.

## 길이(돌진·띠·끌기 갈고리, trigger_range도 같이)·폭·반지름 배율.
@export var length_by_level: PackedFloat32Array = PackedFloat32Array()
@export var width_by_level: PackedFloat32Array = PackedFloat32Array()
@export var radius_by_level: PackedFloat32Array = PackedFloat32Array()
## 끌어옴·밀어냄 거리 배율.
@export var pull_by_level: PackedFloat32Array = PackedFloat32Array()
@export var push_by_level: PackedFloat32Array = PackedFloat32Array()
## 돌진 걸리는 시간·이어치기 틈·회복 배율 (작을수록 빠름. 이어치기 틈은 규칙 0.3~0.7초를 BossLevels가 지킨다).
@export var charge_time_by_level: PackedFloat32Array = PackedFloat32Array()
@export var follow_gap_by_level: PackedFloat32Array = PackedFloat32Array()
@export var recovery_by_level: PackedFloat32Array = PackedFloat32Array()
## 그 난이도의 예고 · 숨었다 떨어지기의 굳은 뒤 (초, 배율이 아님). 비었거나 0이면 그대로, 원래보다 짧아지지 않는다.
@export var windup_by_level: PackedFloat32Array = PackedFloat32Array()
@export var leap_lock_by_level: PackedFloat32Array = PackedFloat32Array()
## 막아 두기 벽 쌍을 이만큼 더 (경복궁 무게추). 동시 상한(path_wall_cap)도 그만큼 같이 오른다.
@export var wall_pairs_add_by_level: PackedInt32Array = PackedInt32Array()
## 여러 발 쏘기(shot_count)에 이만큼 더 (우두머리 원거리 견제: 한산 조총 부채 3 → 5발).
@export var shots_add_by_level: PackedInt32Array = PackedInt32Array()
## 1이면 이어치기가 없는 그 공격 끝에 같은 공격을 한 번 더 이어 붙인다 (다시 겨눔, 틈 repeat_gap초 — 지옥 일제 사격 두 번).
@export var repeat_by_level: PackedInt32Array = PackedInt32Array()
@export var repeat_gap: float = 0.5
## 난이도별로 그 공격에 함께 깔 표시 (BossMarkData, 칸이 null이거나 없으면 원래 marks 그대로 — 초충도 침 세 덩이).
@export var marks_by_level: Array[BossMarkData] = []
## 난이도별로 이어 치기 (칸이 null이거나 없으면 없음): 이어치기 없는 공격에만, 첫 타를 피했을 때만 둘째 타가 피한 자리를 다시 겨눈다
## (EnemyAttackData.follow_if_evaded — 어려움 읽는 수 '이어 치기'). 틈 follow_by_level_gap초 (BossLevels가 규칙 0.3초 아래로 안 내림).
@export var follow_by_level: Array[EnemyAttackData] = []
@export var follow_by_level_gap: float = 0.4
## 그 이어 치기를 하는 몫 (난이도별 0~1, FollowShare). 비면 늘 (예전 그대로), 0이면 그 난이도에는 안 붙는다 (보스 틀이 보통에 어려움 것을 읽어도).
@export var follow_share_by_level: PackedFloat32Array = PackedFloat32Array()
## 몫에 들어 이어 칠 때 첫 타 뒤 회복 (초, 0이면 첫 타의 회복 그대로). 안 이어 치면 첫 타의 때릴 틈이 그대로 남는다.
@export var follow_recovery: float = 0.0
## 그 둘째 타 뒤에 꼭 쉬는 초 (0이면 둘째 타의 회복 그대로): 광폭 빠르기가 회복을 줄여도 잘 피한 사람이 때릴 틈.
@export var follow_rest: float = 0.0
## 0보다 크면 칠 때 영웅이 이만큼(px)보다 멀리 있을 때만 (고리 밖으로 나간 쪽).
@export var follow_min_dist: float = 0.0
## 난이도별로 바꿔 까는 장판 (독·불 바닥). 칸이 null이거나 없으면 원래 patch 그대로.
@export var patch_by_level: Array[GroundPatchData] = []


## 초로 적은 칸 (없거나 0이면 base, base보다 짧게는 안 함).
static func secs(arr: PackedFloat32Array, level: int, base: float) -> float:
	return maxf(base, arr[mini(level, arr.size() - 1)]) if level >= 0 and not arr.is_empty() else base


static func at(arr: PackedFloat32Array, level: int) -> float:
	if level < 0 or arr.is_empty():
		return 1.0
	return arr[mini(level, arr.size() - 1)]
