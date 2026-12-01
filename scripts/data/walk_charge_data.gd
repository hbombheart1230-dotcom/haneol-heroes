class_name WalkChargeData
extends Resource
## 걸음 기운 (W1, 사용자 2026-12-01 "걷기가 내닫기보다 손해라 내닫기만 함"): 내닫지 않고 걸으면 기운이 차고,
## 가득 찬 채 내닫아 치면(DashAutoSkill) 센 한 방이 된다. 내닫기는 약하게 하지 않는다 — 걷기를 내닫기의 준비로.
## 표시는 몸 뒤 붓 획 꼬리 (WalkChargeTail, 사용자 B안, 글자 없음). 4번 기 모으기 고리와 다른 모양, 붉은색 안 씀.

const PATH := "res://data/feel/walk_charge.tres"

## 끄면 예전과 똑같다 (기운도 표시도 없음).
@export var enabled: bool = true
## 걸어서 가득 차는 시간(초), 서 있으면 초당 빠지는 몫, 걷는다고 치는 빠르기 몫 (MoveBodyData.min_ratio와 같게).
@export var fill_time: float = 0.7
@export var stand_drain: float = 0.5
@export var min_ratio: float = 0.1

@export_group("가득 찬 내닫아 치기")
## 피해 배율 (내닫기 자동 배율에 곱함), 부채꼴 더하기(도), 맞은 잡몹 휘청(초, 우두머리·정예·중장병은 없음).
@export var damage_mult: float = 2.0
@export var cone_add_deg: float = 80.0
@export var stagger_time: float = 0.4

@export_group("붓 획 꼬리")
## 바닥 꼬리를 그릴지 (사용자 2026-12-01 시험판 10 "그 원 지워, 방해돼": 끔 — 기술 효과를 가렸다). 기운 셈·센 한 방은 그대로.
@export var show_tail: bool = true
## 길이·굵기 (기운 0 → 1), 먹 색, 가득 찼을 때 끝 빛 (한지색 비백), 발 높이(몸 반지름 배율).
@export var tail_len: Vector2 = Vector2(14.0, 110.0)
@export var tail_width: Vector2 = Vector2(4.0, 16.0)
@export var ink: Color = Color(0.08, 0.08, 0.1, 0.78)
@export var glow: Color = Color(0.95, 0.91, 0.8, 0.95)
@export var foot_down: float = 0.8


static func get_default() -> WalkChargeData:
	var d := load(PATH) as WalkChargeData
	return d if d else WalkChargeData.new()
