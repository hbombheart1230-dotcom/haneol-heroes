class_name BossSpeedSet
extends Resource
## 대장 빠르기 묶음 (BossSpeed, 12-17): 단계 = 와키 설정(BossModeData)의 빠르기 숫자 (걷기 speed_mult·두 속도 tempo·쉬는 틈·회복).
## 틀·필살(frame·big_beat)은 쓰지 않는다. 시험판은 toggle_id 스위치 차례의 levels[차례], Play 빌드·시뮬은 pick.

@export var levels: Array[BossModeData] = []
@export var pick: BossModeData
@export var toggle_id: StringName = &"boss_speed"
