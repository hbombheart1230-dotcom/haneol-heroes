class_name DashEmptyCueData
extends Resource
## 내닫기 칸이 비어 튕길 때의 신호 (사용자 고름, 폴드 다섯 판에서 82번 "안 먹었나?"): 그림·소리·진동만, 내닫기 판정·칸 수·채움은 그대로.
## 칸 없는 내닫기 한 번에 DashEmptyCue(영웅 발밑 먼지 + 몸 움찔)와 칸 점 흔들림(Hud)과 낮고 마른 소리 하나.

const PATH := "res://data/feel/dash_empty_cue.tres"

## 켬이면 보이고 들린다 (끄면 예전 그대로).
@export var show: bool = true
## 연달아 튕겨도 이 간격(초)에 한 번만.
@export var gap: float = 0.25
## 신호 길이(초): 먼지·움찔·칸 흔들림이 이 안에 끝난다.
@export var duration: float = 0.2
## 몸이 튕긴 쪽으로 움찔하는 거리(px, 그림만)와 시간(초).
@export var nudge_px: float = 12.0
@export var nudge_time: float = 0.12
## 있는 붓 먼지(발밑 내닫기·멈춤 먼지)를 이 몫으로 줄여 푸석하게 (알 수·속도·크기·수명).
@export var dust_scale: float = 1.4
## 먼지 빛: 옅은 한지빛 (끝은 투명), 튕긴 반대쪽으로 낮게 퍼진다 (퍼짐 각도).
@export var dust_color: Color = Color(0.93, 0.9, 0.8, 0.85)
@export var dust_spread_deg: float = 70.0
## 소리 (Feedback.play 종류, 있는 발소리를 낮은 음높이로)와 음높이.
@export var sfx: StringName = &"step"
@export var sfx_pitch: float = 0.62
## 진동 (설정 "타격 진동"이 켜져 있을 때만): 길이(ms), 세기. 아주 약하게.
@export var haptic_ms: int = 8
@export var haptic_amp: float = 0.1
## 화면 아래 빈 칸 점: 좌우 흔들림(px)·흔들림 횟수·금빛이 도는 정도 (0~1).
@export var pip_shake_px: float = 6.0
@export var pip_shakes: float = 3.0
@export var pip_glow: float = 0.7

static var _cached: DashEmptyCueData


static func get_default() -> DashEmptyCueData:
	if _cached == null:
		_cached = load(PATH) as DashEmptyCueData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = DashEmptyCueData.new()
	return _cached
