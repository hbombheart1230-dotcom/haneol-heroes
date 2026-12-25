class_name InputSensitivity
extends RefCounted
## 설정 "내닫기 감도"(GameSettings.dash_sense)·"기 모으기 시작"(GameSettings.charge_start) 단계 → 실제 값.
## 수치는 data/input/sensitivity.tres. 판정하는 쪽(TouchController·SkillGesture)이 쓸 때마다 읽으므로 바꾸면 바로 먹는다.

const DATA: InputSensitivityData = preload("res://data/input/sensitivity.tres")
## 시험·시뮬 고정: 켜 두면 저장된 단계(GameSettings, 판 중 TouchController가 user://settings.cfg에서 다시 읽어도)와 상관없이 보통.
## 게임은 늘 꺼져 있다 (pin_normal은 BossSim.reset_globals·시험 훅만 부른다).
static var pinned: bool = false


static func steps() -> int:
	return DATA.labels.size()


static func normal() -> int:
	return DATA.normal_step


static func label(step: int) -> String:
	return DATA.labels[_clamp(step)]


## 멈췄다 튕기기 거리·속도 기준에 곱할 값 (보통 1).
static func flick_scale() -> float:
	return DATA.flick_scale[normal() if pinned else _clamp(GameSettings.dash_sense)]


## 이동 중·꺾어 잇기·다시 잡기·조준 기준에 곱할 값 (보통 1).
static func move_flick_scale() -> float:
	return DATA.move_scale[normal() if pinned else _clamp(GameSettings.dash_sense)]


## 튕김 판정에 지금 단계의 배수를 넣는다 (누를 때마다: 판 중에 바꿔도 다음 누름부터).
static func apply(t: TouchMoveInput) -> void:
	var i := normal() if pinned else _clamp(GameSettings.dash_sense)
	t.flick_scale = DATA.flick_scale[i]
	t.move_flick_scale = DATA.move_scale[i]
	t.rest_rise = DATA.rest_rise[i]
	t.regrip_rise = DATA.regrip_rise[i]


## 손짓 모으기 시작 시간에 더할 초 (보통 0).
static func hold_offset() -> float:
	return DATA.hold_offset[normal() if pinned else _clamp(GameSettings.charge_start)]


## 모으기 시작 시간의 바닥 (초).
static func hold_floor() -> float:
	return DATA.hold_floor[normal() if pinned else _clamp(GameSettings.charge_start)]


## 시뮬·봇·시험은 늘 보통 (BossSim.reset_globals, 시험 묶음마다 GameTimeResetHook): 단계를 보통으로 + 고정.
static func pin_normal() -> void:
	GameSettings.dash_sense = normal()
	GameSettings.charge_start = normal()
	pinned = true


## 설정 값이 판정에 먹는지 보는 시험만 푼다 (끝나면 pin_normal).
static func unpin() -> void:
	pinned = false


static func _clamp(step: int) -> int:
	return clampi(step, 0, steps() - 1)
