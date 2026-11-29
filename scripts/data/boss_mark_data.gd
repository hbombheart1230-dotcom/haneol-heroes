class_name BossMarkData
extends Resource
## 우두머리 공격 예고와 같은 시각에 다른 자리에서도 터지는 표시 (BossMark, EnemyAttackData.marks): 화약 단지(둘레 여러 원)·
## 불배 흘려보내기(영웅을 지나는 긴 띠). 피해는 그 공격의 damage (난이도 배율이 이미 들어간 값), 대시로 피하면 회피.

enum Shape { CIRCLE, BAND }
## 표시를 놓는 법: AROUND = 예고 자리 둘레 고리에 count개 (첫 각도는 씨앗), ACROSS = 예고 자리를 지나 보스→영웅에 가로인 띠.
enum Place { AROUND, ACROSS }

@export var shape: Shape = Shape.CIRCLE
@export var place: Place = Place.AROUND
## 몇 개, 예고 자리에서 얼마나 떨어져서(px, AROUND).
@export var count: int = 2
@export var spread: float = 170.0
## 원 반지름(px).
@export var radius: float = 80.0
## 띠 길이·폭(px, BAND).
@export var band_length: float = 1400.0
@export var band_width: float = 120.0
## 터질 때 이펙트 (비면 없음).
@export var vfx: SkillVfxData
