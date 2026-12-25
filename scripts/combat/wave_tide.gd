class_name WaveTide
extends RefCounted
## 물결의 숨 (순수 로직, 12-25 사용자 승인): 졸병을 한 마리씩 채우지 않고 밀물로 나눠 낸다.
## 밀물 (WaveData.tide마리까지 한꺼번에, 한 방향) → 정점 (WaveSetData.tide_crest_time초 뒤 대형 하나) → 남은 적이 tide_next_left 이하면 다음 밀물.
## 다음 밀물이 화면 밖에서 걸어 들어오는 동안이 숨이다 (따로 비우지 않음). 나올 적·대형의 수는 그대로, 차례만 다시 묶는다.
## WaveRunner가 물결마다 하나씩 만든다 (tide 0이면 없음 = 예전 그대로). 나오는 자리는 SpawnTide.

var data: WaveSetData
## 밀물마다 낼 졸병 수.
var sizes: PackedInt32Array = PackedInt32Array()
## 지금 밀물 (0부터, 아직 없으면 -1)과 그 밀물에서 더 낼 수, 시작한 뒤 지난 초.
var index := -1
var left := 0
var age := 0.0
## 지금 밀물이 오는 방향(라디안)과 그 방향을 고른 밀물 번호 (SpawnTide가 고른다).
var dir := 0.0
var dir_for := -1


func _init(p_data: WaveSetData, p_sizes: PackedInt32Array) -> void:
	data = p_data
	sizes = p_sizes


## 차례를 밀물로 다시 묶는다: [새 차례, 밀물마다 졸병 수]. 밀물 = 졸병 size까지 (고르게 나눔) + 그 뒤 대형.
## 한 밀물에 대형이 둘이 되면 뒤(없으면 앞)의 빈 밀물로 옮긴다. when_left가 있는 대형과 정예 자리(null)는 맨 뒤 그대로.
static func arrange(queue: Array, size: int) -> Array:
	var units: Array = []
	var forms: Array = []  # [대형, 앞에 선 졸병 수]
	var tail: Array = []
	for x: Variant in queue:
		if x == null or (x is FormationData and (x as FormationData).when_left >= 0):
			tail.append(x)
		elif x is FormationData:
			forms.append([x, units.size()])
		else:
			units.append(x)
	var out: Array = []
	var counts := PackedInt32Array()
	if units.is_empty() or size <= 0:
		return [queue, counts]
	var n := ceili(float(units.size()) / size)
	for k in n:
		@warning_ignore("integer_division")
		counts.append(units.size() * (k + 1) / n - units.size() * k / n)
	var crest: Array = []
	for k in n:
		crest.append([])
	for f: Array in forms:
		(crest[_slot(crest, _tide_at(counts, int(f[1])))] as Array).append(f[0])
	var at := 0
	for k in n:
		out.append_array(units.slice(at, at + counts[k]))
		out.append_array(crest[k])
		at += counts[k]
	out.append_array(tail)
	return [out, counts]


## 졸병 before마리 뒤에 서던 대형이 드는 밀물.
static func _tide_at(counts: PackedInt32Array, before: int) -> int:
	var sum := 0
	for k in counts.size():
		sum += counts[k]
		if before <= sum:
			return k
	return counts.size() - 1


static func _slot(crest: Array, want: int) -> int:
	for k in range(want, crest.size()):
		if (crest[k] as Array).is_empty():
			return k
	for k in range(want - 1, -1, -1):
		if (crest[k] as Array).is_empty():
			return k
	return want


func tick(delta: float) -> void:
	age += delta


## 차례 맨 앞 front를 지금 내도 되는지 (동시 상한은 WaveRunner가 따로 본다).
func may(front: Variant, alive: int) -> bool:
	if front == null or (front is FormationData and (front as FormationData).when_left >= 0):
		return true
	if front is FormationData:
		return alive <= data.tide_next_left or (age >= data.tide_crest_time and alive <= data.tide_crest_left)  # 일찍 쓸었으면 바로 (비어 보이지 않게)
	return left > 0 or index < 0 or alive <= data.tide_next_left


## front를 냈다.
func take(front: Variant) -> void:
	if front == null or front is FormationData:
		return
	if left <= 0:
		index += 1
		left = sizes[mini(index, sizes.size() - 1)]
		age = 0.0
	left -= 1


## 지금 막 낸 졸병이 이 밀물에서 몇째인지 (0부터).
func nth() -> int:
	return sizes[clampi(index, 0, sizes.size() - 1)] - left - 1
