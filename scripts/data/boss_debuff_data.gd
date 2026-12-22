class_name BossDebuffData
extends Resource
## 대장 디버프 기술 (12-23 사용자 "좋아! 굿", EnemyAttackData.debuff): 이 공격이 맞으면 영웅에게 한동안 거는 방해. 실행은 BossDebuff.
## 규칙 (노트 boss_debuffs_12-23/design.md): 한 번에 하나만 · 끝나면 제어 버팀(CcGuard) · 손을 아예 못 쓰는 동안은 안 다침 ·
## 걸린 동안 대장은 큰 수를 새로 시작하지 않음 (지옥만 정해진 수 하나를 겹침, overlap) · 예고는 난이도로 줄이지 않음.
## 배열 순번 = 고른 난이도 (0 보통 · 1 어려움 · 2 지옥, 짧으면 마지막 값).

## TETHER 쇠사슬 끌기 (와키, BossTether): 사슬이 팽팽해져 대장 쪽으로 계속 끌림. 내닫기 한 번이면 끊기고 대장이 비틀거린다.
enum Kind { TETHER }

@export var kind: Kind = Kind.TETHER
## 걸려 있는 시간(초) · 그동안 끌려가는 거리(px, 가만히 있을 때).
@export var seconds: PackedFloat32Array = PackedFloat32Array([0.9, 1.3, 1.5])
@export var pull_px: PackedFloat32Array = PackedFloat32Array([200.0, 340.0, 440.0])
## 걸린 동안 걷기 배율 (반대로 걸으면 그만큼 덜 끌림).
@export var walk_mult: float = 0.5
## 이만큼(초) 남았을 때 이어지는 수의 예고가 시작된다 (끌리는 동안 겹침, 0 = 다 끝난 뒤). 예고는 적어도 이 길이.
@export var overlap: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.9])
## 빠져나왔을 때 대장이 비틀거리는 시간(초).
@export var break_reel: float = 1.2
## 걸린 순간 위 띠 글 (판마다 처음 word_times번) · 크기.
@export var word: String = ""
@export var word_times: int = 2
@export var word_px: int = 84


static func at(a: PackedFloat32Array, mode: int) -> float:
	return a[clampi(mode, 0, a.size() - 1)] if a.size() > 0 else 0.0
