class_name CounterPromptData
extends Resource
## 피한 뒤 반격 시간 신호의 겉모습 (SkillButtonDrawer). 사용자 12-16 '추천' 가: 화면 가운데 아이콘·외침·막대를 빼고
## 오른쪽 아래 기술 단추(손 모드는 '톡' 자리)가 반격 아이콘으로 바뀌어 숨 쉬고, 남은 시간은 단추 둘레 붓 호로.
## 빨강(예고)·금빛(무력화)은 쓰지 않는다 — 한지빛·먹빛만.

const PATH := "res://data/ui/counter_prompt.tres"
static var _cached: CounterPromptData

@export_group("단추 숨쉬기")
## 아이콘이 커졌다 작아지는 빠르기(번/초)와 폭(반지름 배).
@export var pulse_hz: float = 2.2
@export var pulse_amp: float = 0.1
## 손 모드(단추 없음)에서 '톡' 자리 반격 얼굴을 기술 원보다 몇 배 크게.
@export var hand_face_scale: float = 1.1
## 얼굴 뒤 한지빛 번짐 (숨쉬기 따라 진해진다).
@export var halo_color: Color = Color(0.94, 0.95, 0.96, 0.32)
@export var halo_scale: float = 1.75
@export_group("남은 시간 붓 호")
## 호 반지름 = 얼굴 반지름 × ring_scale (네모 아이콘 모서리 1.41 밖). 위에서 시작해 시계 방향으로 남은 만큼.
@export var ring_scale: float = 1.45
@export var ring_thick: float = 15.0
@export var ring_color: Color = Color(0.93, 0.95, 0.97, 0.95)
## 다 찬 고리 밑칠 (빈 자리도 보이게, 옅은 먹 붓 고리 한 장).
@export var ring_back: Color = Color(0.05, 0.05, 0.07, 0.5)
## 먹 방울 사이 / 굵기 (작을수록 촘촘, InkPaint.dot_arc).
@export var ring_spacing: float = 0.35
## 끝 무렵 깜빡임: 남은 비율이 low_k 아래면 호 진하기가 low_pulse_hz로 (1 - low_dim)까지 내려갔다 올라온다.
@export var low_k: float = 0.3
@export var low_pulse_hz: float = 6.0
@export var low_dim: float = 0.35
@export_group("열린 순간 퍼짐")
## 반격 시간이 열리면 burst_time초 동안 붓 고리가 (1 + burst_grow)배까지 퍼지며 사라진다.
@export var burst_time: float = 0.3
@export var burst_grow: float = 0.9
@export var burst_color: Color = Color(0.95, 0.96, 0.97, 0.9)

static func get_data() -> CounterPromptData:
	if _cached == null:
		_cached = load(PATH) as CounterPromptData
		if _cached == null:
			_cached = CounterPromptData.new()
	return _cached
