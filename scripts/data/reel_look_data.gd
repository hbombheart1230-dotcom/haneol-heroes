class_name ReelLookData
extends Resource
## 휘청 (틀 밖 무력화) 새 모습 (12-16 연구, 사용자 '휘청 안내는 너무 짧아 표시도 너무 구려' — 세 번째 무력화 읽기 불만 → 뿌리 다시 짜기).
## 시험 스위치 '휘청 모습' (data/feel/test_toggles.tres → enabled) 새로/지금. 끄면 20.9 그대로 (1.0초, 얕은 꺾임, 먹 띠 위 '휘청!' 글).
## 켜면: 길이 plain_time, 몸이 더 깊이 꺾임, 대장 옆에 붓글씨 '휘청'이 그어졌다 마름, 발밑 금빛 붓 고리가 남은 시간만큼 줄어듦, 짧은 징.

@export var enabled: bool = true
## 휘청 길이 (초). 지금은 틀의 plain_break_time (1.0).
@export var plain_time: float = 1.8

@export_group("몸")
## 주저앉은 자세(hold)의 이 비율까지 꺾인다 (지금 BreakSlumpData.plain_depth 0.45).
@export var depth: float = 0.85
## 영웅 반대쪽으로 밀리는 넉백 (비틀 물러남). 0이면 제자리.
@export var step_back: float = 350.0

@export_group("붓글씨")
@export var word: Texture2D
## 글 높이 (화면 px, 대장 크기와 상관없이 읽히게).
@export var word_height: float = 120.0
## 대장 머리 기준 자리 (몸 반지름 배수): 오른쪽 위.
@export var word_offset: Vector2 = Vector2(1.25, -3.9)
## 그어지는 초 · 마르며 사라지는 초 (휘청 끝에 맞춤).
## 글이 내려가지 않는 화면 위 띠 (화면 높이 비율, 대장 체력 막대·기세 칸 아래).
@export var word_top: float = 0.14
@export var write_time: float = 0.35
@export var dry_time: float = 0.45
## 글 색 (한지빛, 금·빨강 아님) · 먹 그림자 색 · 그림자 어긋남 (px).
@export var word_color: Color = Color(0.96, 0.92, 0.82, 1.0)
@export var shadow_color: Color = Color(0.03, 0.03, 0.05, 0.85)
@export var shadow_px: Vector2 = Vector2(4.0, 5.0)

@export_group("발밑 고리 (금빛 = 무력화 전용)")
@export var ring_color: Color = Color(1.0, 0.8, 0.32, 0.95)
## 고리 크기 (몸 반지름 × 그림 크기 배수) · 붓 굵기.
@export var ring_scale: float = 1.9
@export var ring_width: float = 9.0
## 고리 밑 빈 길 (먹, 다 줄어든 자리) · 줄어드는 끝 금빛 방울 크기 (붓 굵기 배수).
@export var track_color: Color = Color(0.03, 0.03, 0.05, 0.55)
@export var head_scale: float = 1.8
## 깨진 순간 고리 밑 먹 번짐 (짙기, 처음 이 초 동안 옅어짐).
@export var ring_wash_alpha: float = 0.45
@export var ring_wash_time: float = 0.5

@export_group("소리")
## 지금의 국악 stagger_gugak 대신 (빈 값이면 그대로).
@export var sound: StringName = &"gugak_jing"
