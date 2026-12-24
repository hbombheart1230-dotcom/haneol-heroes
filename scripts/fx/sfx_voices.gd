class_name SfxVoices
extends RefCounted
## 효과음 재생기 고르기 (순수 로직, S3). 재생기 수는 고정, 소리마다 우선순위·동시 최대 수가 있다.
## 1) 같은 종류가 이미 max_same개 울리면 그중 가장 오래된 것을 다시 쓴다 (군중 명중음이 다른 소리를 밀어내지 않게).
## 2) 빈 재생기가 있으면 그것.
## 3) 없으면 우선순위가 같거나 낮은 것 중 (가장 낮은 → 가장 오래된) 것을 끊는다. 모두 더 높으면 -1 (안 냄).

var kinds: Array[StringName] = []
var prios: Array[int] = []
var starts: Array[float] = []
## 이번 프레임에 새로 시작한 소리 (admit·note): 프레임 번호, 합, 종류별.
var _frame := -1
var _frame_total := 0
var _frame_kinds := {}
## 떼 소리 이어짐: 종류 → [마지막 시각, 몇 번째].
var _stack := {}


func _init(count: int) -> void:
	kinds.resize(count)
	prios.resize(count)
	starts.resize(count)
	for i in count:
		kinds[i] = &""
		prios[i] = 0
		starts[i] = -INF


## 이 프레임에 kind를 하나 더 시작해도 되나 (상한 0 = 없음). prio가 keep_prio 이상이면 늘 된다.
func admit(kind: StringName, prio: int, frame: int, max_same: int, max_total: int, keep_prio: int) -> bool:
	if frame != _frame:
		_frame = frame
		_frame_total = 0
		_frame_kinds.clear()
	if prio >= keep_prio:
		return true  # 중요한 소리는 늘 내고 합에도 넣지 않는다 (확인음 뒤의 무기 소리가 밀려나지 않게)
	if max_total > 0 and _frame_total >= max_total:
		return false
	return max_same <= 0 or int(_frame_kinds.get(kind, 0)) < max_same


## 시작한 소리를 이번 프레임 수에 넣는다 (admit 뒤, 재생기를 잡았을 때). 겹 소리(prio < keep_prio)만 센다.
func note(kind: StringName, prio: int, keep_prio: int) -> void:
	if prio >= keep_prio:
		return
	_frame_total += 1
	_frame_kinds[kind] = int(_frame_kinds.get(kind, 0)) + 1


## 이 종류가 window초 안에 몇 번째로 이어지는지 (처음 = 0). 부를 때마다 센다.
func stacked(kind: StringName, now: float, window: float) -> int:
	var last: Array = _stack.get(kind, [-INF, 0])
	var n := int(last[1]) + 1 if now - float(last[0]) < window else 0
	_stack[kind] = [now, n]
	return n


## playing[i]: i번 재생기가 지금 울리는 중인지. 반환: 쓸 재생기 번호 (-1이면 내지 않음).
func pick(kind: StringName, prio: int, max_same: int, now: float, playing: Array[bool]) -> int:
	var same := -1
	var same_n := 0
	for i in kinds.size():
		if playing[i] and kinds[i] == kind:
			same_n += 1
			if same < 0 or starts[i] < starts[same]:
				same = i
	if max_same > 0 and same_n >= max_same:
		return _take(same, kind, prio, now)
	for i in kinds.size():
		if not playing[i]:
			return _take(i, kind, prio, now)
	var best := -1
	for i in kinds.size():
		if prios[i] > prio:
			continue
		if best < 0 or prios[i] < prios[best] or (prios[i] == prios[best] and starts[i] < starts[best]):
			best = i
	return _take(best, kind, prio, now) if best >= 0 else -1


func _take(i: int, kind: StringName, prio: int, now: float) -> int:
	kinds[i] = kind
	prios[i] = prio
	starts[i] = now
	return i
