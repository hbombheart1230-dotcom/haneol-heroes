class_name FormationCycle
extends RefCounted
## 대형 사격 주기 (순수 로직, FormationData): FORM(모이기) → MOVE → HALT → AIM → RELOAD → MOVE …
## AIM은 바깥(FormationBrain)이 구성원 모두의 겨눔을 같은 순간 시작한 뒤, 모두 쏘고 나면 aim_done()으로 끝낸다.

enum Phase { FORM, MOVE, HALT, AIM, RELOAD }

var data: FormationData
var phase: Phase = Phase.FORM
var left: float = 0.0
## 이번 틱에 새로 들어간 단계 (없으면 -1): 바깥이 단계 시작 일을 한 번만 하도록.
var entered: int = -1


func _init(d: FormationData) -> void:
	data = d
	left = d.form_time if d else 0.0


## arrived = 움직임을 일찍 끝낼 조건 (ADVANCE가 stop_range에 닿음 등). ready = 구성원이 다 모였는지 (FORM).
## walk_in = 대형 가운데가 화면 밖이라 걸어 들어오는 중 (12-13 A): 멈춤(HALT)에서 겨눔으로 넘어가지 않고 멈춤 시간을 처음부터 다시 둔다
## → 화면에 들면 halt_time 뒤 겨눔(예고) → 쏨. 장전(RELOAD)은 그대로 센다 (사격 간격은 줄지 않음).
func tick(delta: float, arrived: bool = false, ready: bool = true, walk_in: bool = false) -> void:
	entered = -1
	if phase == Phase.AIM:
		return
	left -= delta
	match phase:
		Phase.FORM:
			if ready and left <= 0.0:
				_go(Phase.MOVE, data.move_time)
		Phase.MOVE:
			if arrived or left <= 0.0:
				_go(Phase.HALT, data.halt_time)
		Phase.HALT:
			if walk_in:
				left = data.halt_time
			elif left <= 0.0:
				_go(Phase.AIM, 0.0)
		Phase.RELOAD:
			if left <= 0.0:
				_go(Phase.MOVE, data.move_time)


## 바깥이 이미 겨눔을 시작했다 (북 첫 박, FormationDrum): 걷기·멈춤을 건너뛰어 겨눔 단계로.
func aim_now() -> void:
	phase = Phase.AIM
	left = 0.0


## 모두 쐈다 (또는 겨눌 사람이 없다): 장전으로.
func aim_done() -> void:
	if phase == Phase.AIM:
		_go(Phase.RELOAD, data.reload_time)


## 겨눔을 시작하지 못하고 멈춤으로 돌아간다 (절반 넘게 화면 밖, FormationAim).
func halt_again() -> void:
	if phase == Phase.AIM:
		_go(Phase.HALT, data.halt_time)


func is_moving() -> bool:
	return phase == Phase.MOVE or phase == Phase.FORM


func _go(p: Phase, t: float) -> void:
	phase = p
	left = t
	entered = p
