class_name PilsalIceSinkData
extends Resource
## 얼음에 빠지는 기꺾 그림의 맞춤 값 (모용희, PilsalAnswerData.ice_sink → PilsalIceSink). 그림만 — 판정·기꺾 길이와 상관없다.

@export_group("빠짐")
## 빠지는 깊이 (그림 키의 몫). 버티는 자세(pose)에서 물이 골반 뼈에 닿는 값: 허리띠 위(배·가슴·두 팔·어깨·머리)는 늘 물 밖 (사용자 12-24
## "상반신은 전부 나오게"). 꺼질 때와 솟을 때는 골반이 더 높아 물은 이보다 아래다. 자세를 바꾸면 tools/shots/ice_sink_shot.gd로 다시 잰다.
@export var depth: float = 0.16
## 빠진 동안 기꺾 자세를 숙이는 정도 (1 = 다른 기꺾처럼 다 웅크림, 작을수록 상체를 세운다).
@export var pose: float = 1.0
## 꺼지는 초 · 솟는 초 · 솟은 뒤 자국이 사라지는 초.
@export var drop_time: float = 0.26
@export var rise_time: float = 0.4
@export var fade_time: float = 0.5
## 출렁임: 크기(깊이의 몫) · 초당 횟수 · 잦아드는 빠르기.
@export var bob: float = 0.08
@export var bob_rate: float = 1.1
@export var bob_calm: float = 1.3

@export_group("금")
## 금 한 벌이 뻗는 초 · 한 벌의 줄기 수 · 못 푼 필살에서 금이 남는 초.
@export var crack_time: float = 0.16
@export var crack_rays: int = 5
@export var crack_linger: float = 0.6

@export_group("물과 얼음")
## 물 자리 반폭 · 얼음 조각이 둘러선 거리 (몸 반지름의 배).
@export var water_wide: float = 1.75
@export var shard_ring: float = 1.65
## 들린 얼음 조각마다 x 각(라디안) · y 길이(px) · z 기울기.
@export var shards: PackedVector3Array = PackedVector3Array([Vector3(-0.2, 34, 0.9), Vector3(0.55, 20, 1.6), Vector3(1.75, 14, -1.2), Vector3(2.45, 27, -1.5), Vector3(3.3, 40, -0.7)])
## 물결: 초당 퍼지는 횟수 · 시작·끝 반지름 (몸 반지름의 배) · 진하기.
@export var ripple_rate: float = 0.7
@export var ripple_from: float = 0.95
@export var ripple_to: float = 1.6
@export var ripple_alpha: float = 0.7

@export_group("물 튐")
@export var splash_drops: int = 10
@export var splash_speed: float = 430.0
@export var splash_fall: float = 1500.0
@export var splash_time: float = 0.65
