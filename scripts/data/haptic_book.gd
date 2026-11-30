class_name HapticBook
extends Resource
## 상황별 진동 무늬 모음 (data/feel/haptic_book.tres). HapticPlayer가 읽는다.

@export var cues: Array[HapticCue] = []


func cue(id: StringName) -> HapticCue:
	for c in cues:
		if c and c.id == id:
			return c
	return null


## 그 상황에서 choice(0 지금·1 가·2 나)가 고른 무늬. 없거나 지금이면 null.
func pattern_for(id: StringName, choice: int) -> HapticPattern:
	var c := cue(id)
	return c.pattern(choice) if c else null
