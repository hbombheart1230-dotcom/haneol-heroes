class_name ChargeScatterData
extends Resource
## 모으기가 안 나가고 사라질 때 (사용자 12-13 "맞아서 캔슬이면 티가 좀 더 나게"): 발밑 고리가 먹 조각으로 깨져 흩어지고,
## 둔탁한 '툭'·짧은 진동·머리 위 작은 흰 글씨. 발동(번쩍임·금빛)과 확실히 다르게: 붉은·금빛은 쓰지 않는다.
## 날거나 쓰러진 동안 아직 살아 있는 모으기(일어나면 나감)는 고리를 깜빡여 유지한다.
## data/feel/charge_scatter.tres (없으면 이 기본값).

@export_group("깨진 고리 조각")
## 조각 수, 흩어지는 시간(초), 조각이 날아가는 거리(px, 고리 반지름 밖으로), 조각 획 굵기(px), 조각 하나가 덮는 호(고리 몫 0~1).
@export var shards: int = 6
@export var time: float = 0.3
@export var spread: float = 46.0
@export var thick: float = 12.0
@export var arc_share: float = 0.6
## 조각마다 비틀리는 각(라디안, 끝날 때까지 번갈아 ±), 끝날 때 굵기가 줄어드는 몫(0~1), 조각 하나의 붓 마디 수.
@export var tilt: float = 0.35
@export var thin: float = 0.4
@export var segs: int = 3
## 조각이 떨어지는 정도(px, 끝날 때까지 아래로).
@export var drop: float = 14.0
## 조각 색 (먹), 고리가 없을 때의 반지름(px).
@export var ink: Color = Color(0.09, 0.09, 0.11, 0.9)
@export var radius: float = 52.0

@export_group("소리·진동")
## 둔탁한 '툭' (SoundBank 종류, 비우면 없음)과 음높이 (낮을수록 둔탁).
@export var sfx: StringName = &"thud"
@export var sfx_pitch: float = 0.72
## 짧은 진동 (HapticBook charge_scatter, 무늬 '지금'일 때 한 번짜리 ms·세기, 0이면 없음).
@export var haptic_ms: int = 28
@export var haptic_amp: float = 0.45

@export_group("머리 위 글씨")
@export var label: String = "흩어짐"
@export var label_color: Color = Color(0.97, 0.96, 0.93, 1.0)
@export var label_size: int = 30
## 영웅 발에서 위로 (px).
@export var label_rise: float = 120.0

@export_group("날며 살아 있는 모으기")
## 깜빡임: 초당 횟수, 가장 흐릴 때 투명도 배율.
@export var blink_hz: float = 5.0
@export var blink_min: float = 0.25
