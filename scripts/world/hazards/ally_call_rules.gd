class_name AllyCallRules
extends RefCounted
## 아군 장면 부르기 충전 (AllyCallData): 싸움 시간으로 차고, 다 차면 쓸 때까지 남고, 판마다 uses번. 순수 로직.

var data: AllyCallData
var fill_s := 0.0
var used := 0


func _init(d: AllyCallData = null) -> void:
	data = d if d else AllyCallData.get_default()


func need() -> float:
	return data.charge_time if used == 0 else data.recharge_time


func left() -> int:
	return maxi(data.uses - used, 0)


func ready() -> bool:
	return left() > 0 and fill_s >= need()


func fill() -> float:
	return clampf(fill_s / maxf(need(), 0.001), 0.0, 1.0)


## 판이 흐르는 동안 부른다. 이번 틱에 막 찼으면 true (번쩍임·소리 한 번).
func tick(delta: float) -> bool:
	if left() == 0 or ready():
		return false
	fill_s += delta
	return ready()


## 쓴다 (찼을 때만). 썼으면 true.
func use() -> bool:
	if not ready():
		return false
	used += 1
	fill_s = 0.0
	return true
