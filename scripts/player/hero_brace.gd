class_name HeroBrace
extends RefCounted
## 잠깐 단단해짐 (광개토 벽력돌파 끌어모으기 뒤, ThunderTrailSkill.brace_*): seconds초 동안 받는 피해 × mult.
## Player._take_hit이 피해에 곱하고, EvadeRim이 남은 시간만큼 금빛 테두리를 그린다.

var left: float = 0.0
var total: float = 0.0
var mult: float = 1.0
## 테두리 색 (알파 0이면 회피 금테 색 EvadeRimData.color 그대로).
var color: Color = Color(0, 0, 0, 0)


func start(seconds: float, p_mult: float, p_color: Color = Color(0, 0, 0, 0)) -> void:
	if seconds <= 0.0:
		return
	left = maxf(left, seconds)
	total = left
	mult = clampf(p_mult, 0.0, 1.0)
	color = p_color


func tick(delta: float) -> void:
	left = maxf(left - delta, 0.0)


func active() -> bool:
	return left > 0.0


## 받을 피해 (단단할 때 줄인다, 최소 1).
func apply(amount: int) -> int:
	return maxi(roundi(amount * mult), 1) if active() else amount


## 0~1 테두리 진하기 (남은 비율).
func strength() -> float:
	return left / total if active() and total > 0.0 else 0.0
