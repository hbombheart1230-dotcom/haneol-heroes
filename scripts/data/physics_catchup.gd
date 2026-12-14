class_name PhysicsCatchup
extends Resource
## 밀린 물리 따라잡기 (끊김 12-13, 메인 결정 a): 한 프레임이 늦으면 다음 프레임에 물리를 몇 걸음까지 몰아 돌릴지 (Engine.max_physics_steps_per_frame).
## 엔진 기본 8이면 한 번 늦은 프레임이 8걸음 몰림 → 다시 늦음으로 번져 100~150ms 프레임이 2초까지 이어졌다 (S20 한산 1·2물결).
## 4·3이면 그때 게임이 잠깐 느려지는 대신 끊김이 짧다. 시험 화면 '밀린 물리 따라잡기'(8 / 4 / 3)로 고르고, 출시 빌드는 파일 값(4)만 쓴다.
## 판 시작(MainWiring, TestToggles.apply 뒤)에 넣는다. headless(시뮬·시험)와 빨리 돌리는 봇(초당 물리 ≠ 60)은 건드리지 않는다 — 봇이 스스로 정한 값을 지킨다.

const PATH := "res://data/feel/physics_catchup.tres"
const BASE_TICKS := 60

## 한 프레임에 몰아 돌릴 물리 걸음 최대.
@export_range(1, 8) var max_steps: int = 4


## 판 시작: 고른 값을 엔진에 넣는다 (넣으면 참).
static func apply() -> bool:
	if not wants(DisplayServer.get_name() == "headless", Engine.physics_ticks_per_second):
		return false
	return put(load(PATH) as PhysicsCatchup)


## 엔진에 넣기 (없으면 그대로, 넣으면 참).
static func put(d: PhysicsCatchup) -> bool:
	if d == null:
		return false
	Engine.max_physics_steps_per_frame = d.max_steps
	return true


## 넣을 판인지: 화면이 있고 제 빠르기(초당 물리 60)일 때만.
static func wants(headless: bool, ticks: int) -> bool:
	return not headless and ticks == BASE_TICKS
