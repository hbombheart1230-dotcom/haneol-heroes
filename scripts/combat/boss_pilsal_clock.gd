class_name BossPilsalClock
extends RefCounted
## 필살 시계 (BossFrameData.pilsal_lines·pilsal_repeat, 순수 로직): 체력 비율이 줄을 처음 넘으면 필살 하나를 걸어 두고(pending),
## 마지막 줄을 넘은 뒤로는 repeat초마다 또 건다. 한 번에 여러 줄을 넘어도 걸린 필살은 하나 (겹치지 않게).
## BossBigBeat가 tick하고, 필살을 시작하면 take, 시작 전에 접히면 pending을 되돌린다.

var lines: PackedFloat32Array
var repeat: float = 0.0
## 걸린 필살이 있나.
var pending: bool = false
## 넘은 줄 수.
var crossed: int = 0
## 다음 되풀이까지 (초, 마지막 줄 전에는 INF).
var repeat_left: float = INF


func _init(p_lines: PackedFloat32Array = PackedFloat32Array(), p_repeat: float = 0.0) -> void:
	lines = p_lines
	repeat = p_repeat


## 체력 비율 hp_frac, 지난 시간 delta.
func tick(hp_frac: float, delta: float) -> void:
	if repeat_left < INF:
		repeat_left -= delta
		if repeat_left <= 0.0:
			pending = true
			repeat_left += repeat
	while crossed < lines.size() and hp_frac <= lines[crossed]:
		crossed += 1
		pending = true
		if crossed == lines.size() and repeat > 0.0:
			repeat_left = repeat


## 걸린 필살을 시작한다 (BossBigBeat._arm).
func take() -> void:
	pending = false
