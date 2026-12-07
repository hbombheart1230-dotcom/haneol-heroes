class_name FixedGiantData
extends Resource
## 고정 거대형 우두머리 (BossFeelData.fixed_giant, 벤치마크 유형 '고정 거대형' — 명량 구루시마, 사용자 12-08 지정):
## 우두머리는 제자리(걷기·쫓기 0은 EnemyData·BossFeelData에서)이고 경기장이 움직인다 — 조류가 영웅을 늘 한쪽으로 민다 (내닫기 중엔 안 밂).
## 큰 박자(물때)가 시작될 때마다 조류가 반대로 돈다. 정해진 공격(open_after)을 친 뒤 open_time초 동안만 제대로 맞는다
## (뱃전이 낮아짐: 몸이 sink_px만큼 내려앉음). 그 밖에는 받는 피해 × closed_mult.

## 조류 세기 (px/초)와 첫 방향 (정규화해서 씀).
@export var current_speed: float = 70.0
@export var current_dir: Vector2 = Vector2.RIGHT
## 큰 박자가 시작될 때 조류를 뒤집나.
@export var flip_on_beat: bool = true
## 이 이름(EnemyAttackData.resource_name)의 공격을 친 뒤 뱃전이 낮아진다.
@export var open_after: PackedStringArray = PackedStringArray()
## 뱃전이 낮아진 시간 (초).
@export var open_time: float = 3.0
## 뱃전이 높을 때 받는 피해 배율 (0 = 그때만 맞음).
@export var closed_mult: float = 0.0
## 낮아질 때 몸이 내려앉는 깊이 (px, 그림만)와 내려앉는·올라오는 시간 (초).
@export var sink_px: float = 36.0
@export var sink_time: float = 0.25
