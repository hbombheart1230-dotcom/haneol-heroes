class_name BossSpeedSet
extends Resource
## 대장 빠르기 묶음 (BossSpeed, 12-17): 단계 = 와키 설정(BossModeData)의 빠르기 숫자 (걷기 speed_mult·두 속도 tempo·쉬는 틈·회복).
## 틀·필살(frame·big_beat)은 쓰지 않는다. 시험판은 toggle_id 스위치 차례의 levels[차례], Play 빌드·시뮬은 pick.

@export var levels: Array[BossModeData] = []
@export var pick: BossModeData
@export var toggle_id: StringName = &"boss_speed"
## 단계별 쿨 곱 (levels와 같은 차례, 사용자 12-21 '1+2'): 쿨을 gap 범위로 잘라 넣는 대신 원래 쿨 × 이 값.
## 와키처럼 원래 쿨이 이미 범위 안이면 잘라 넣기로는 단계 차이가 없었다 (예고 간격 2.06/2.06/2.05초). 0 이하 = 잘라 넣기 (옛 길).
@export var cooldown_mults: Array[float] = [1.0, 0.85, 0.7]


## 설정 m의 쿨 곱 (levels에 없거나 0 이하면 -1 = 잘라 넣기).
func cooldown_mult(m: BossModeData) -> float:
	var i := levels.find(m)
	return cooldown_mults[i] if i >= 0 and i < cooldown_mults.size() and cooldown_mults[i] > 0.0 else -1.0
