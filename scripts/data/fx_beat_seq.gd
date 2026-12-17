class_name FxBeatSeq
extends Resource
## 한 기술의 짜인 연출 (FxBeat 묶음): 예비 → 충격 → 잇기 → 흩어짐을 작은 그림 여럿이 시간 순서로 맡는다.
## 어느 영웅·기술에나 건다 (SkillDef 쪽 @export beats). 끄면 예전 그대로 (본 그림만).

@export var enabled: bool = true
@export var beats: Array[FxBeat] = []
## 새 판 (시험 스위치 gate.fresh가 켜면 이것을 튼다). 비면 늘 이 묶음.
@export var fresh_seq: FxBeatSeq
@export var gate: FxLookGate


## 지금 틀 묶음: gate가 켜져 있고 새 판이 있으면 새 판.
func live() -> FxBeatSeq:
	return fresh_seq if fresh_seq and gate and gate.fresh else self
