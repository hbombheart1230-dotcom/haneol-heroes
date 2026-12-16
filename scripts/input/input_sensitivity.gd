class_name InputSensitivity
extends RefCounted
## 설정 "내닫기 감도"(GameSettings.dash_sense)·"기 모으기 시작"(GameSettings.charge_start) 단계 → 실제 값.
## 수치는 data/input/sensitivity.tres. 판정하는 쪽(TouchController·SkillGesture)이 쓸 때마다 읽으므로 바꾸면 바로 먹는다.

const DATA: InputSensitivityData = preload("res://data/input/sensitivity.tres")


static func steps() -> int:
	return DATA.labels.size()


static func normal() -> int:
	return DATA.normal_step


static func label(step: int) -> String:
	return DATA.labels[_clamp(step)]


## 튕김 거리·속도 기준에 곱할 값 (보통 1).
static func flick_scale() -> float:
	return DATA.flick_scale[_clamp(GameSettings.dash_sense)]


## 손짓 모으기 시작 시간에 더할 초 (보통 0).
static func hold_offset() -> float:
	return DATA.hold_offset[_clamp(GameSettings.charge_start)]


## 시뮬·봇은 늘 보통 (BossSim.reset_globals).
static func pin_normal() -> void:
	GameSettings.dash_sense = normal()
	GameSettings.charge_start = normal()


static func _clamp(step: int) -> int:
	return clampi(step, 0, steps() - 1)
