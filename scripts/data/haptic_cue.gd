class_name HapticCue
extends Resource
## 상황 하나(예: 잡몹 처치)의 진동 무늬 후보. 설정 "진동 무늬"가 지금(0) / 가(1) / 나(2) 중 하나를 고른다.
## 지금 = 예전 그대로 (예전에 진동이 없던 상황이면 진동 없음).

@export var id: StringName = &""
## 상황 이름 (화면·시험용).
@export var label: String = ""
@export var choice_a: HapticPattern
@export var choice_b: HapticPattern


## choice 1 = 가, 2 = 나. 그 밖(0 = 지금)은 null.
func pattern(choice: int) -> HapticPattern:
	match choice:
		1: return choice_a
		2: return choice_b
	return null
