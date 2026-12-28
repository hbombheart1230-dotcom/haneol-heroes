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
## 바닥 재질 (PatchFloor 셰이더, 27): 있으면 물든 원과 고리 대신 이것. 색·진하기는 재질 것이 이긴다.
@export var look: PatchLookData
@export_group("불길 (12-23 소다)")
## 켜면 물든 원과 둘레 고리 대신 땅 위 낮은 불길 (그림 없이 엔진이 그림, FlowFlames): 불줄기의 두 끝이 판정 원의 끝이라 고리 없이도 자리가 보인다.
@export var flame: FlowFlamesData
@export_group("번지는 둥근 불 (35)")
## 있으면 재질·불길 대신 이 색의 번지는 불 (FirePool): 맞기 직전 가운데에서 퍼지고, 꺼질 때 가장자리부터. 치는 순간의 다른 그림도 안 그린다.
@export var pool: FlowPaletteData
