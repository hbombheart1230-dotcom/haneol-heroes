class_name BossSpeedSet
extends Resource
## 대장 빠르기 묶음 (BossSpeed): 단계 목록과 기본(pick). 시험판은 toggle_id 스위치 차례의 levels[차례].

@export var levels: Array[BossSpeedData] = []
@export var pick: BossSpeedData
@export var toggle_id: StringName = &"boss_speed"
