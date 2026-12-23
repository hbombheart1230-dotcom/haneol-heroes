class_name GroundPatchData
extends Resource
## 적 공격이 남기는 장판 (GroundPatch, EnemyAttackData.patch): 밟고 있는 동안만 영웅이 느려진다 (내닫기 중엔 안 걸림).
## 제어(CcGuard)로 치지 않는다: 안 밟으면 그만이라. 그림은 EnemyAura 장판과 같은 먹 번짐 + 붓 고리.

## 반지름(px), 영웅 걷기 배율(1 미만), 남는 시간(초), 같은 적이 남긴 장판 상한 (넘으면 오래된 것부터 지움).
@export var radius: float = 110.0
@export var slow_mult: float = 0.55
@export var duration: float = 5.0
@export var cap: int = 2
## 번짐 색과 진하기 (붉은 인주는 적 위험 예고 전용이라 장판은 그 땅 색).
@export var color: Color = Color(0.35, 0.5, 0.2, 1.0)
@export var alpha: float = 0.32
## 사라질 때 옅어지는 시간(초).
@export var fade: float = 0.6

## 독 장판: 밟고 있는 동안 hurt_every초마다 영웅 최대 체력 × hurt_frac 피해 (0이면 느려짐만). 풀불 화상처럼
## 피격 무적·밀쳐내기 없이 (서 있으면 계속 닳는다). 내닫기 중엔 안 걸림. 사용자 2026-12-02 "독은 풀고" (초충도 어려움·지옥).
@export var hurt_frac: float = 0.0
@export var hurt_every: float = 0.5
@export_group("불길 획 (12-23 소다)")
## 켜면 물든 원과 둘레 고리 대신 땅에 누운 불길 붓 획 몇: 획의 두 끝이 판정 원의 끝이라 고리 없이도 자리가 보인다. null = 예전 원.
@export var flame_piece: BandPieceData
@export var flame_stroke: ElementStrokeData
## 획마다 (가운데에서 위아래 자리, 길이 = 그 높이에서 원 폭의 몫) — 반지름 1 기준.
@export var flame_rows: PackedVector2Array = PackedVector2Array()
## 굵기·휨 (반지름의 몫), 늦게 나오는 초 (터짐이 먼저 보이게), 일렁임 세기.
@export var flame_width: float = 0.42
@export var flame_bend: float = 0.12
@export var flame_delay: float = 0.2
@export var flame_boil: float = 0.05
## 획마다 가운데를 축으로 돌림(°) ± (가로줄처럼 쌓이지 않게; 원의 현이라 돌려도 원 안).
@export var flame_turn: float = 16.0
