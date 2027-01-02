class_name PhysicsCatchup
extends Resource
## 밀린 물리 따라잡기 (끊김 12-13, 메인 결정 a): 한 프레임이 늦으면 다음 프레임에 물리를 몇 걸음까지 몰아 돌릴지 (Engine.max_physics_steps_per_frame).
## 엔진 기본 8이면 한 번 늦은 프레임이 8걸음 몰림 → 다시 늦음으로 번져 100~150ms 프레임이 2초까지 이어졌다 (S20 한산 1·2물결).
## 4·3이면 그때 게임이 잠깐 느려지는 대신 끊김이 짧다. 12-18부터 3, 40부터 2.
## 2인 까닭 (S20 cap_1231: 초충도2·묵포도 네 판, 5초씩 3과 2를 번갈아): 적 14마리 넘게 몰릴 때 50ms+ 프레임이 분당 214 → 13,
## 대신 그때 게임이 3~4% 더 느리게 흐른다 (빠르기 0.97 → 0.94). 적이 적을 때는 둘이 같다.
## 판 시작(MainWiring)에 넣는다. headless(시뮬·시험)와 빨리 돌리는 봇(초당 물리 ≠ 60)은 건드리지 않는다 — 봇이 스스로 정한 값을 지킨다.

const PATH := "res://data/feel/physics_catchup.tres"
const BASE_TICKS := 60

## 한 프레임에 몰아 돌릴 물리 걸음 최대.
@export_range(1, 8) var max_steps: int = 2
## 깊은 멈춤(Engine.time_scale ≤ freeze_scale) 동안의 걸음 최대 (12-18 4타 끊김: S20 4타 명중 50ms+ 프레임의 절반이 멈춤 중 3걸음).
## 멈춤 중 한 걸음은 게임 시간 약 1.6ms만 나아가서 빼도 보이지 않는다. 0 = 끔.
@export_range(0, 8) var freeze_steps: int = 2
@export_range(0.0, 1.0) var freeze_scale: float = 0.1

## 판 시작에 넣은 값 (follow가 멈춤 뒤 돌려놓을 값). 0 = 넣지 않음 (headless·빠른 봇: follow도 아무것도 안 함).
static var _put: PhysicsCatchup


## 판 시작: 고른 값을 엔진에 넣는다 (넣으면 참).
static func apply() -> bool:
	if not wants(DisplayServer.get_name() == "headless", Engine.physics_ticks_per_second):
		return false
	return put(load(PATH) as PhysicsCatchup)


## 엔진에 넣기 (없으면 그대로, 넣으면 참).
static func put(d: PhysicsCatchup) -> bool:
	if d == null:
		return false
	_put = d
	Engine.max_physics_steps_per_frame = d.max_steps
	return true


## 지금 시간 배율에 맞는 걸음 최대 (순수 계산).
static func steps_for(d: PhysicsCatchup, scale: float) -> int:
	if d.freeze_steps > 0 and scale <= d.freeze_scale:
		return mini(d.max_steps, d.freeze_steps)
	return d.max_steps


## GameTime이 Engine.time_scale을 바꿀 때마다: 깊은 멈춤 동안만 걸음을 줄인다 (판 시작에 넣지 않았으면 아무것도 안 함).
static func follow(scale: float) -> void:
	if _put == null:
		return
	var n := steps_for(_put, scale)
	if Engine.max_physics_steps_per_frame != n:
		Engine.max_physics_steps_per_frame = n


## 넣은 값을 잊는다 (시험 정리).
static func forget() -> void:
	_put = null


## 넣을 판인지: 화면이 있고 제 빠르기(초당 물리 60)일 때만.
static func wants(headless: bool, ticks: int) -> bool:
	return not headless and ticks == BASE_TICKS
