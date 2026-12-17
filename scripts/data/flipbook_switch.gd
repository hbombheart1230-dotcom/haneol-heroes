class_name FlipbookSwitch
extends Resource
## 시험 스위치 '여러 장 효과' (새로 / 지금): 새로면 FlipbookCue·사슬 층이 켜진다. 지금이면 예전 그림 그대로.

const PATH := "res://data/vfx/flipbook/flipbook_switch.tres"

@export var on: bool = true

static var _d: FlipbookSwitch


static func is_on() -> bool:
	if _d == null:
		_d = load(PATH) as FlipbookSwitch if ResourceLoader.exists(PATH) else FlipbookSwitch.new()
	return _d.on
