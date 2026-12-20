class_name BossElementSwitch
extends Resource
## 시험 스위치 '대장 원소' (지금 / 새로, 12-20): 새로면 대장 벌(EnemyFxSet.element)의 원소 붓 획이 그 꼴의 휘두름 그림을 대신한다.
## 지금이면 예전 그림 그대로. 판정·수치·예고 시간은 어느 쪽이든 같다 (그림만).

const PATH := "res://data/vfx/element/boss_element_switch.tres"

@export var on: bool = false

static var _d: BossElementSwitch


static func is_on() -> bool:
	if _d == null:
		_d = load(PATH) as BossElementSwitch if ResourceLoader.exists(PATH) else BossElementSwitch.new()
	return _d.on


## 시험·촬영용: 값을 바로 바꾼다 (붙잡아 둔 사본에).
static func set_on(v: bool) -> void:
	is_on()
	_d.on = v
