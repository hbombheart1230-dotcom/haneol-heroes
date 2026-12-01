class_name WalkChargeData
extends Resource
## 걸음 기운 (W1, 사용자 2026-12-01 "걷기가 내닫기보다 손해라 내닫기만 함"): 내닫지 않고 걸으면 기운이 차고,
## 가득 찬 채 내닫으면 그 내닫기가 길게 나간다 (DashAutoSkill, 긴 내닫기). 내닫기는 약하게 하지 않는다 — 걷기를 내닫기의 준비로.
## 표시는 왼쪽 아래 내닫기 고리 줄을 두르는 녹색 고리·쌓인 수 단추 (WalkBandDrawer)와 긴 내닫기 자국 (LongDashFx). 바닥 꼬리는 끔. 붉은색 안 씀.

const PATH := "res://data/feel/walk_charge.tres"

## 끄면 예전과 똑같다 (기운도 표시도 없음).
@export var enabled: bool = true
## 걸어서 가득 차는 시간(초), 서 있으면 초당 빠지는 몫, 걷는다고 치는 빠르기 몫 (MoveBodyData.min_ratio와 같게).
@export var fill_time: float = 0.7
@export var stand_drain: float = 0.5
@export var min_ratio: float = 0.1

@export_group("긴 내닫기")
## 쌓인 것을 써서 내닫으면 그 내닫기 거리 배율 (사용자 2026-12-01 "내닫기 길어짐이 눈에 보이고 좋을 듯, 대신 확 티 나게": 1.7배),
## 그 내닫기 동안 내닫아 치기 피해 배율 (2배 유지). 예전의 부채꼴 +80°·잡몹 휘청은 뺐다 (화면을 덜 가리게).
## 기운은 내닫기를 시작할 때 쓴다 (맞히지 못해도 — 길어진 내닫기 자체가 보상).
@export var dash_mult: float = 1.7
@export var damage_mult: float = 2.0
## 시작 순간 멈춤(실제 초, 멈춤 끔 설정이면 없음)·끝 흔들림·소리 한 겹.
@export var start_stop: float = 0.06
@export var start_stop_scale: float = 0.05
@export var end_trauma: float = 0.35
@export var sfx: StringName = &"gugak_buk"

@export_group("긴 내닫기 자국")
## 지나간 길: 먹 꼬리 굵기·금빛 줄 굵기, 먹 잔상 수·크기, 끝 먹 튐 수·크기, 남는 시간(초).
@export var trail_width: float = 30.0
@export var trail_core_width: float = 6.0
@export var trail_ink: Color = Color(0.08, 0.08, 0.1, 0.85)
@export var trail_gold: Color = Color(0.98, 0.8, 0.32, 0.6)
@export var ghosts: int = 5
@export var ghost_radius: float = 22.0
@export var splash: int = 7
@export var splash_radius: float = 7.0
@export var trail_life: float = 0.8

@export_group("고리·쌓임")
## 걸어서 고리가 다 차면 쌓이는 긴 내닫기 최대 수 (메인 기본값 3).
@export var max_stacks: int = 3
## 왼쪽 아래 노란 내닫기 고리 줄을 바깥에서 두르는 녹색 고리 (읽기 전용): 굵기·고리 줄과 간격, 바탕·차는 색.
## 녹색: 주황은 붉은 적 예고와 헷갈려서 (메인 결정). 쌓인 수는 줄 오른쪽 녹색 단추에 숫자로, 하나 쌓일 때 번쩍.
@export var ring_width: float = 6.0
@export var ring_gap: float = 10.0
@export var ring_track: Color = Color(0.08, 0.08, 0.1, 0.5)
@export var ring_fill: Color = Color(0.35, 0.85, 0.45, 0.95)
@export var badge_radius: float = 22.0
@export var badge_fill: Color = Color(0.22, 0.62, 0.32, 0.95)
@export var badge_text: Color = Color(0.97, 0.97, 0.9, 1.0)
@export var badge_flash: float = 0.35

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
