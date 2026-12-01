class_name BigHitData
extends Resource
## 큰 한 방 (BigHit): 우두머리·중간 우두머리·정예의 예고가 있는 큰 공격은 영웅 최대 체력의 몇 %로 친다.
## 테스터 "완전 쉽다, 그냥 맞고 깬다" → 사용자 "맞으면 죽는다" (2026-12-01, 메인 기본값).
## 난이도 원칙 "난이도는 수치를 올리지 않는다"(SmartsLadder)의 예외 — 사용자가 직접 요청한 큰 한 방에 한해 난이도별 값을 둔다.
## 작은 공격(min_damage 아래)·사격·졸병은 그대로.

## 이 피해(난이도 단계 곱하기 전 데이터 피해) 이상인 공격만 큰 한 방. 그 아래는 데이터 피해 그대로.
@export var min_damage: int = 20
## 피해가 이만큼이면 띠 꼭대기 (min_damage → 띠 바닥, 사이는 고르게). 내려찍기 25·덮치기 32 같은 더 큰 공격이 더 아프게.
@export var top_damage: int = 32
## 난이도(보통·어려움·지옥 = EnemySpawner.difficulty_mode)별 영웅 최대 체력 대비 띠 바닥·꼭대기.
## 묶음 배열 기본값은 비워 둔다 (값은 data/combat/big_hit.tres).
@export var frac_low_by_level: PackedFloat32Array = PackedFloat32Array()
@export var frac_high_by_level: PackedFloat32Array = PackedFloat32Array()
