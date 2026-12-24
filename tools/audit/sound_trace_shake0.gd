extends "res://tools/audit/sound_trace.gd"
## 떨쳐내기 느낌을 묶지 않은 판 (shake_feel_gap 0 = 예전): sound_trace.gd와 한 작업에서 이어 돌려 싸움이 같은지 견준다.


func _initialize() -> void:
	BossShake.DATA.shake_feel_gap = 0.0
	super()
