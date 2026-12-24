class_name DashCharges
extends RefCounted
## 대시(무영보) 충전 관리. 충전은 한 번에 1개씩 순차 회복된다.

signal charges_changed(charges: int)

var max_charges: int = 2
## 충전 1개 회복 시간(초). 실험 초기값.
var recharge_time: float = 1.2

var charges: int = 2
## 지켜 둔 찬 칸 수 (파란 칸, 긴 내닫기: DashAutoSkill이 정한다). 덤 비용(try_consume_spare)은 이만큼은 건드리지 않는다.
var reserved: int = 0
var _progress: float = 0.0
## 칸이 비어 튕긴 신호의 간격·길이 시계 (그림·소리만, 판정에 안 닿음).
var empty_gate := DashEmptyGate.new()


func _init(p_max_charges: int = 2, p_recharge_time: float = 1.2) -> void:
	max_charges = maxi(p_max_charges, 1)
	recharge_time = maxf(p_recharge_time, 0.01)
	charges = max_charges


func is_full() -> bool:
	return charges >= max_charges


## 덤 비용 (내닫아 친 대가 등): 지켜 둔 칸(파란 칸) 밖의 찬 칸(노란 칸)이 있을 때만 하나 쓴다. 없으면 이번엔 받지 않는다.
func try_consume_spare() -> bool:
	if charges <= reserved:
		return false
	return try_consume()


func can_consume() -> bool:
	return charges > 0


## 다음 충전까지 진행률 0~1 (가득 차 있으면 0).
func get_recharge_ratio() -> float:
	return 0.0 if is_full() else _progress / recharge_time


func try_consume() -> bool:
	if charges <= 0:
		return false
	charges -= 1
	charges_changed.emit(charges)
	return true


## 덤으로 한 칸 (정예를 잡은 보상). 이미 가득이면 false.
func give() -> bool:
	if is_full():
		return false
	charges += 1
	charges_changed.emit(charges)
	return true


func update(delta: float) -> void:
	empty_gate.tick(delta)
	if is_full():
		_progress = 0.0
		return
	_progress += delta
	while _progress >= recharge_time and not is_full():
		_progress -= recharge_time
		charges += 1
		charges_changed.emit(charges)
	if is_full():
		_progress = 0.0
