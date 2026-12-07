class_name FormationVolley
extends RefCounted
## 대형의 무리 차례 사격 (FormationData.fire_groups, 적 다양화 4묶음 12-08): 겨눔 차례에 앞 무리만 바로 겨누고
## 뒤 무리는 group_gap초씩 늦게 차례로 (한산 세 줄 교대 사격·명량 십자 두 줄 번갈아). 무리 1이면 아무것도 늦추지 않는다 (예전 그대로).
## FormationBrain이 겨눔 차례마다 split → 매 틱 due로 꺼낸다. 순수 로직이라 시험에서 직접 부른다.

## 늦춘 구성원과 남은 시간 [[적, 초], …].
var _queue: Array = []


## 겨눌 수 있는 구성원을 무리로 나눈다: 가장 앞 무리는 반환(지금 겨눔), 나머지는 늦춰 둔다. 앞 무리가 다 쓰러졌으면 다음 무리가 바로.
func split(d: FormationData, able: Array) -> Array:
	_queue.clear()
	if d.fire_groups <= 1 or able.is_empty():
		return able
	var first := d.fire_groups
	for e in able:
		first = mini(first, FormationLayout.group_of(d, (e as Enemy).formation_slot))
	var now: Array = []
	for e in able:
		var g := FormationLayout.group_of(d, (e as Enemy).formation_slot) - first
		if g <= 0:
			now.append(e)
		else:
			_queue.append([e, g * d.group_gap])
	return now


## delta만큼 흘려 차례가 된 구성원 (살아 있는 것만). 한 무리가 같은 틱에 함께 나온다.
func due(delta: float) -> Array:
	var out: Array = []
	var keep: Array = []
	for q in _queue:
		q[1] -= delta
		if q[1] > 0.0:
			keep.append(q)
		elif is_instance_valid(q[0]):
			out.append(q[0])
	_queue = keep
	return out


## 늦춘 무리 가운데 가장 앞 무리를 지금 꺼낸다 (앞 무리가 아무도 못 겨눴을 때, 검토 12-08: 앞줄이 가려 멈춘 채 겨눔이 끝나지 않던 것).
## 남은 무리 시간도 그만큼 당긴다.
func next_group() -> Array:
	if _queue.is_empty():
		return []
	var t := INF
	for q in _queue:
		t = minf(t, float(q[1]))
	return due(t)


func pending() -> bool:
	return not _queue.is_empty()


func clear() -> void:
	_queue.clear()
