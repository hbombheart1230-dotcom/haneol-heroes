class_name WalkChargeData
extends Resource
## 걸음 기운 (W1, 사용자 2026-12-01 "걷기가 내닫기보다 손해라 내닫기만 함"): 내닫지 않고 걸으면 기운이 차고,
## 가득 찬 채 내닫으면 그 내닫기가 길게 나간다 (DashAutoSkill, 긴 내닫기). 내닫기는 약하게 하지 않는다 — 걷기를 내닫기의 준비로.
## 표시는 왼쪽 아래 내닫기 칸 줄을 두르는 고리와 파란 칸 (WalkBandDrawer), 긴 내닫기 자국 (LongDashFx). 바닥 꼬리는 끔. 붉은색 안 씀.

const PATH := "res://data/feel/walk_charge.tres"

## 끄면 예전과 똑같다 (기운도 표시도 없음).
@export var enabled: bool = true
## 걸어서 가득 차는 시간(초), 서 있으면 초당 빠지는 몫, 걷는다고 치는 빠르기 몫 (MoveBodyData.min_ratio와 같게).
@export var fill_time: float = 0.7
@export var stand_drain: float = 0.5
@export var min_ratio: float = 0.1

@export_group("긴 내닫기")
## 파란 칸을 써서 내닫으면 그 내닫기 거리 배율 (사용자 2026-12-01 "내닫기 길어짐이 눈에 보이고 좋을 듯, 대신 확 티 나게": 1.7배),
## 그 내닫기 동안 내닫아 치기 피해 배율 (2배 유지). 예전의 부채꼴 +80°·잡몹 휘청은 뺐다 (화면을 덜 가리게).
## 기운은 내닫기를 시작할 때 쓴다 (맞히지 못해도 — 길어진 내닫기 자체가 보상).
@export var dash_mult: float = 1.7
@export var damage_mult: float = 2.0
## 적에 닿으면 그 자리에서 멈춤 (사용자 2026-12-01 가안: 빈 곳으로 낼 때만 끝까지 — 1.7배로 적을 지나쳐 시뮬이 느려졌다).
@export var stop_on_hit: bool = true
## 멈추는 적은 내닫는 쪽 이 각도(전체) 안만 (붙은 적에게서 빠져나가는 내닫기는 멈추지 않게).
@export var stop_cone_deg: float = 90.0
## 파란 칸 지키기 (메인 결정 2026-12-01): 백스텝·내닫아 친 대가 같은 보통 칸 쓰기는 노란 칸부터.
## 내닫아 친 대가(strike_extra_charge)는 노란 칸이 없으면 이번엔 받지 않는다 — 긴 내닫기 한 번에 파란 칸 둘이 비지 않게.
@export var spare_blue: bool = true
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
## 붓 그림 (2026-12-02 사용자: "너무 네모야, 붓획처럼"): 곧은 선·동그라미 대신 끝이 갈라지는 붓 그림을 길 따라 늘여 쓴다.
## 자국 몸통 (오른쪽 끝이 뾰족한 획 — 나간 쪽이 붓끝), 금빛 심 (가는 획), 잔상 (흩뿌린 먹), 끝 먹 튐.
@export var trail_tex: Texture2D = preload("res://assets/vfx/brush_stroke.png")
@export var core_tex: Texture2D = preload("res://assets/vfx/ink_streak.png")
@export var ghost_tex: Texture2D = preload("res://assets/vfx/dash_spray.png")
@export var splash_tex: Texture2D = preload("res://assets/vfx/brush_splat.png")
## 몸통 굵기 = trail_width × 이 값 (붓 그림은 위아래 여백·갈라진 털이 있어 실제 먹은 더 가늘다).
@export var trail_tex_thick: float = 2.6

@export_group("고리·파란 칸")
## 왼쪽 아래 노란 내닫기 칸 줄을 두르는 고리 (읽기 전용, 조용히 참): 굵기·칸 줄과 간격, 바탕·차는 색.
## 고리가 다 차면 찬 노란 칸 하나가 파란 칸(긴 내닫기)이 된다: 색 + 은은한 빛 + 겹 테두리로 노란 칸과 모양도 다르게, 바뀌는 순간만 반짝.
## 파랑 (사용자 결정, 주황은 붉은 적 예고와 헷갈림). 순신 물빛과 겹침은 보고 참고 — 대안 하늘색·흰빛 금색.
@export var ring_width: float = 3.0
@export var ring_gap: float = 9.0
@export var ring_track: Color = Color(0.08, 0.08, 0.1, 0.3)
@export var ring_fill: Color = Color(0.45, 0.7, 1.0, 0.7)
@export var pip_blue: Color = Color(0.3, 0.58, 1.0, 1.0)
@export var pip_glow: Color = Color(0.55, 0.78, 1.0, 0.35)
@export var pip_edge: Color = Color(0.9, 0.96, 1.0, 0.95)
@export var pip_flash: float = 0.4
## 칸이 모두 파랑일 때 백스텝이 칸을 쓰면 그 파란 칸이 빠지는 시간(초): 파랑이 오그라들며 흩어진다 (조용히 없어지지 않게).
@export var pip_lost: float = 0.45

@export_group("붓 획 꼬리")
## 바닥 꼬리를 그릴지 (사용자 2026-12-01 시험판 10 "그 원 지워, 방해돼": 끔 — 기술 효과를 가렸다). 기운 셈·센 한 방은 그대로.
@export var show_tail: bool = true
## 길이·굵기 (기운 0 → 1), 먹 색, 가득 찼을 때 끝 빛 (한지색 비백), 발 높이(몸 반지름 배율).
@export var tail_len: Vector2 = Vector2(14.0, 110.0)
@export var tail_width: Vector2 = Vector2(4.0, 16.0)
@export var ink: Color = Color(0.08, 0.08, 0.1, 0.78)
@export var glow: Color = Color(0.95, 0.91, 0.8, 0.95)
## 꼬리 그림 (그림은 시작이 가늘고 끝이 굵은 붓 획 — 뒤 끝에서 발 쪽으로 그려 발이 굵다).
@export var tail_tex: Texture2D = preload("res://assets/vfx/ink_tail.png")
@export var foot_down: float = 0.8


static func get_default() -> WalkChargeData:
	var d := load(PATH) as WalkChargeData
	return d if d else WalkChargeData.new()
