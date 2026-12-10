class_name BossDuelData
extends Resource
## 맞서는 장수 (사용자 12-10 승인, 와키자카만): 거대 우두머리가 아니라 영웅만 한 장수 — 몸은 작게, 발밑 먹 고리는 더 넓고 진하게,
## 싸움은 영웅처럼 (내닫아 들어와 3연타, 마지막 타 뒤 뒤로 내닫아 빠짐, 간판 큰 쓸기 하나). 공격 수치는 우두머리 데이터의 공격(duel_*)에.
## BossFeelData.duel에 건다. 비면(null) 다른 우두머리처럼 거대 (지금 규칙).

@export_group("몸")
## 몸 크기 배율 (그림·몸 판정): 우두머리 boss_size_mult(1.6) 대신.
@export var size_mult: float = 1.25

@export_group("발밑 먹 고리 (BossInk)")
## 고리 반지름·진하기·굵기 배율 (우두머리 등급 값에 곱함, 작은 몸에도 우두머리로 보이게).
@export var ring_scale: float = 1.35
@export var ring_alpha_mult: float = 1.4
@export var ring_width_mult: float = 1.4

@export_group("뒤로 빠지기 (BossFrameStep)")
## 이 이름(resource_name)의 공격 회복이 끝나면 옆걸음 대신 영웅 반대쪽으로 빠르게 뒤로 내닫는다 (연타 마무리 뒤).
@export var backdash_after: PackedStringArray = PackedStringArray(["duel_combo3"])
@export var backdash_px: float = 240.0
## 빠르기 = 이동 속도 × 이 값.
@export var backdash_speed_mult: float = 3.0


## 이 적의 맞서는 장수 설정 (없으면 null).
static func of_data(d: EnemyData) -> BossDuelData:
	return d.boss_feel.duel if d and d.boss_feel else null
