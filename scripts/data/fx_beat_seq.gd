class_name FxBeatSeq
extends Resource
## 한 기술의 짜인 연출 (FxBeat 묶음): 예비 → 충격 → 잇기 → 흩어짐을 작은 그림 여럿이 시간 순서로 맡는다.
## 어느 영웅·기술에나 건다 (SkillDef 쪽 @export beats). 끄면 예전 그대로 (본 그림만).

@export var enabled: bool = true
@export var beats: Array[FxBeat] = []
