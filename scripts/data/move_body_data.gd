class_name MoveBodyData
extends Resource
## 달릴 때 몸무게 (사용자 시험판 6 "무게 중심이 있는지 모르겠음", 하데스 ZagreusStart·ZagreusStop 비교 →
## build/plan/morning/hades_move_2026-11-30.md 안 A). 그림만 움직이고 판정·이동은 그대로 (MoveBody, PlayerPose).
## 기본은 data/feel/move_body.tres, 영웅마다 HeroData.move_body로 바꿀 수 있다.

const PATH := "res://data/feel/move_body.tres"
static var _cached: MoveBodyData

@export_group("출발: 가는 쪽으로 숙임")
@export var start_lean_deg: float = 7.0
@export var start_px: float = 4.0
@export var start_time: float = 0.14
@export_group("멈춤: 몸을 뒤로 젖혀 버팀 (미끄러짐은 HeroData.stop_slide_*)")
@export var stop_lean_deg: float = 6.0
@export var stop_time: float = 0.18
## 최고 속도의 이 몫보다 빨리 가다 손을 떼야 젖힌다.
@export var stop_min_ratio: float = 0.5
@export_group("걸음: 디딜 때 눌림, 사이에 떠오름")
@export var bob_px: float = 2.5
## 디딘 순간 세로 배율 (가로는 그 반만큼 넓어짐), 한 걸음의 앞 몫 동안 풀린다.
@export var step_squash: float = 0.95
@export var squash_part: float = 0.3
## 달리기 한 바퀴에 디딤 수 (왼발·오른발). 걸음 먼지·발소리(PlayerGroundFx)도 이 값을 쓴다.
@export var steps_per_cycle: int = 2
## 최고 속도의 이 몫보다 느리면 걸음 박자를 세지 않는다 (StepFxData.min_speed와 같게 두면 먼지·발소리와 박자가 맞는다).
@export var min_ratio: float = 0.1


static func default() -> MoveBodyData:
	if _cached == null:
		_cached = load(PATH) as MoveBodyData
		if _cached == null:
			_cached = MoveBodyData.new()
	return _cached


static func of(h: HeroData) -> MoveBodyData:
	return h.move_body if h and h.move_body else default()
