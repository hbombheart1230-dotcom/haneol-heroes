class_name BossModeData
extends Resource
## 우두머리 시험 설정 하나 (12-10 와키자카 '지금 / 빠름 / 아주 빠름', BossModePick이 판 시작에 우두머리 데이터 사본에 건다).
## 빈 칸(null)·기본 값은 원본 그대로 — '지금'은 모두 비어 19.2 그대로. 이름(resource_name)이 시험 화면에 보인다.

## 시뮬 스위치 HH_WAKI_MODE 값 (now / fast / vfast).
@export var id: StringName = &""
## 필살 (큰 박자) 갈아 끼우기.
@export var big_beat: BigBeatData
## 보스 틀 갈아 끼우기 (쉬는 장치 hold_scale·몰아치기·피하기·읽기 착지).
@export var frame: BossFrameData
## 걷기·쫓기 속도 배율.
@export var speed_mult: float = 1.0

@export_group("두 속도 (BossModeTempo)")
@export var tempo_on: bool = false
## 예고가 이보다 짧은 맨 공격 = 빠른 작은 수, 나머지 맨 공격 = 느린 큰 수.
@export var small_under: float = 0.7
## 작은 수 예고 범위 (초, x~y로 자름)와 피해 (영웅 최대 체력 몫).
@export var small_windup: Vector2 = Vector2(0.45, 0.6)
@export var small_frac: float = 0.12
## 큰 수 예고 바닥 (초). 큰 수 every번째마다 late_hold초 늦게 친다 (속임).
@export var big_windup_min: float = 0.8
@export var big_late_hold: float = 0.3
@export var big_late_every: int = 2
## 큰 수 예고를 원래 big_src(초, x~y) 범위에서 이 범위로 줄인다 (순서 그대로, 긴 것 → y, 짧은 것 → x, 밖은 자름). (0, 0) = big_windup_min 바닥만.
## 사용자 12-11 '가': 아주 빠름 0.7~0.8, 빠름 같은 몫으로 0.85~0.95.
@export var big_windup: Vector2 = Vector2.ZERO
@export var big_src: Vector2 = Vector2(1.0, 1.2)
## 공격 사이 쉬는 시간 (쿨타임, 초, x~y로 자름)·회복 배율.
@export var gap: Vector2 = Vector2(1.5, 2.0)
@export var recovery_mult: float = 1.0
