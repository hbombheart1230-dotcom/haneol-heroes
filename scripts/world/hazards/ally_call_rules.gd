class_name AllyCallRules
extends RefCounted
## 아군 장면 부르기 충전 (AllyCallData): 싸움 시간으로 차고, 다 차면 쓸 때까지 남고, 판마다 uses번. 순수 로직.

var data: AllyCallData
var fill_s := 0.0
var used := 0
## 낮은 체력 덤(refill)을 이미 줬나: 판마다 한 번.
var bonus_given := false
## 대장이 나타날 때 다시 채움을 이미 줬나: 판마다 한 번.
var boss_given := false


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


## 영웅 피가 처음 25% 아래로 (LowHpRefill): 이미 썼으면 그 판 한 번 더 쓸 수 있게 바로 다시 찬다 (판마다 한 번). 아직 안 썼으면 그대로. 다시 찼으면 true.
func refill() -> bool:
	if bonus_given or left() > 0 or used == 0:
		return false
	bonus_given = true
	used -= 1
	fill_s = need()
	return true


## 대장이 나타났다 (판마다 한 번): 이미 썼으면 바로 다시 찬다. 안 썼으면 그대로 하나만 (쌓이지 않는다). 다시 찼으면 true.
func boss_refill() -> bool:
	if boss_given:
		return false
	boss_given = true
	if left() > 0 or used == 0:
		return false
	used -= 1
	fill_s = need()
	return true


## 다 썼나 (단추는 사라지지 않고 흐려진다).
func spent() -> bool:
	return left() == 0
