extends Node
## redraw_cost.gd의 시계: 물리·처리 한 바퀴의 맨 앞(first)과 맨 뒤(이 노드), 그 뒤 미뤄 둔 부름(= _draw)이 다 비는 때까지를 잰다.

var first: Node
var _p0 := 0
var _p1 := 0
var phys := PackedFloat32Array()
var proc := PackedFloat32Array()
var draws := PackedFloat32Array()


class Front:
	extends Node
	var back: Node

	func _physics_process(_d: float) -> void:
		back.set("_p0", Time.get_ticks_usec())

	func _process(_d: float) -> void:
		back.set("_p0", Time.get_ticks_usec())


func _ready() -> void:
	first = Front.new()
	first.set("back", self)
	first.process_priority = -100000
	first.process_physics_priority = -100000
	process_priority = 100000
	process_physics_priority = 100000
	add_child(first)


func reset() -> void:
	phys.clear()
	proc.clear()
	draws.clear()


func _physics_process(_d: float) -> void:
	_p1 = Time.get_ticks_usec()
	phys.append(_p1 - _p0)
	_end.call_deferred(3)


func _process(_d: float) -> void:
	_p1 = Time.get_ticks_usec()
	proc.append(_p1 - _p0)
	_end.call_deferred(3)


func _end(left: int) -> void:
	if left > 0:
		_end.call_deferred(left - 1)
		return
	draws.append(Time.get_ticks_usec() - _p1)


func line() -> String:
	var f := maxf(proc.size(), 1.0)
	return "ms/틀 물리 %.2f 처리 %.2f 그리기 %.2f" % [_sum(phys) / f, _sum(proc) / f, _sum(draws) / f]


func _sum(a: PackedFloat32Array) -> float:
	var t := 0.0
	for x in a:
		t += x
	return t / 1000.0
