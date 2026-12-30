class_name BotSwap
extends RefCounted
## 봇이 판단하는 동안만 게임 값을 바꿔 두는 한 곳 (12-26): 관문이 숨은 값을 흔들 때 (BotBlind), 예고의 떨어질 자리를 봇이 아는 만큼으로 (BotFocus).
## 물체의 자리는 봇이 안 옮긴다 (12-26: 옮겼다 되돌리기만 해도 엔진의 충돌 셈이 달라져 판이 갈렸다). 아는 자리는 BotSight.at의 답으로만.
## 손이 게임을 건드리는 순간 (내닫기·톡·반격·모으기)은 real로: 게임은 늘 진짜 값으로 셈하고, 그 사이 게임이 바꾼 값은 살린다.
## 자리는 global_position이 아니라 position으로 바꾼다: 부모를 거쳐 되돌리면 끝자리가 밀려 판이 조금씩 갈린다 (12-26 둘째 관문의 흠).

static var _stack: Array = []  # [물체, 이름, 진짜 값, 바꾼 값]


static func put(o: Object, key: StringName, v: Variant) -> void:
	_stack.append([o, key, o.get(key), v])
	o.set(key, v)


## 관문의 body 갈래만 쓴다. to에 꼭 놓는다: 있던 자리에서 재면 끝자리에 진짜 거리가 묻어, 거리가 똑같은 두 적 가운데 누구를 고르나로 샌다 (12-26 셋째 관문).
static func move(n: Node2D, to: Vector2) -> void:
	var up := n.get_parent() as Node2D
	put(n, &"position", up.to_local(to) if up else to)


static func mark() -> int:
	return _stack.size()


## mark 때로 되돌린다.
static func back_to(n: int) -> void:
	while _stack.size() > n:
		var u: Array = _stack.pop_back()
		if is_instance_valid(u[0]):
			(u[0] as Object).set(u[1], u[2])


static func real(act: Callable) -> Variant:
	if _stack.is_empty():
		return act.call()
	for i in range(_stack.size() - 1, -1, -1):
		if is_instance_valid(_stack[i][0]):
			(_stack[i][0] as Object).set(_stack[i][1], _stack[i][2])
	var got: Variant = act.call()
	for u: Array in _stack:
		if is_instance_valid(u[0]):
			u[2] = (u[0] as Object).get(u[1])
			(u[0] as Object).set(u[1], u[3])
	return got
