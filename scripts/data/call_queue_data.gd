class_name CallQueueData
extends Resource
## 부르기 줄 (CallQueue) 값: 한 순간에 서는 묶음 수와 나머지 간격 (사용자 2026-12-01 "대형은 다 나오되 한 순간 최대 2묶음,
## 나머지 1.5초 간격 줄 세움"). 우두머리·중간 우두머리 대형 부르기(BossCalls)와 광폭 부르기가 같은 줄을 쓴다.

const PATH := "res://data/combat/call_queue.tres"

## 한 순간(burst_gap 안)에 바로 서는 묶음 수.
@export var burst_max: int = 2
## 그 뒤 묶음 사이 간격(초).
@export var burst_gap: float = 1.5
## 대형은 한 순간에 하나: 대형이 선 뒤에는 burst_gap 쉬고 다음 묶음 (2026-12-03 S20: 두 대형 16명이 한꺼번에 서서
## 경복궁 우두머리 끝에 30명, 50ms 프레임이 몰림. 수는 그대로, 위 '한 순간 2묶음'을 대형에서만 좁힘).
@export var formation_alone: bool = true


static func get_default() -> CallQueueData:
	return load(PATH) as CallQueueData if ResourceLoader.exists(PATH) else CallQueueData.new()
