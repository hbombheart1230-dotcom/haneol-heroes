class_name SurvivalDirector
extends RefCounted
## 끝없는 싸움 진행 (순수 로직, 노드 없음): 진행표(SurvivalPlan)와 판 시각에서 이 순간의 상한·가중치·숨 고르기·똑똑함,
## 그리고 때가 된 새 상황 동작을 낸다. 실제 세우기는 SurvivalEvents (EnemySpawner 길). 난수 없음 = 같은 판 같은 박자.

enum Act { LINE, WALL, RING, TWIN }
const REPEAT := [SurvivalStep.Event.LINE, SurvivalStep.Event.SWEEP_RING, SurvivalStep.Event.TWIN_SWARM]

var plan: SurvivalPlan
var fired: Array[int] = []  # 낸 동작 (시험·재기 줄)
var _step := -1
var _pending: Array = []  # [시각, Act]
var _next_repeat := INF
var _repeat_i := 0


func _init(p: SurvivalPlan) -> void:
	plan = p


func _cur(t: float) -> SurvivalStep:
	return plan.steps[plan.step_index(t)] if plan and not plan.steps.is_empty() else null


func cap_at(t: float, cap: int) -> int:
	var s := _cur(t)
	return maxi(ceili(cap * s.cap_scale), 1) if s else cap


## 이 칸까지 마지막으로 적힌 가중치 (없으면 빈 것 = 무대 값 그대로).
func weights_at(t: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if plan == null:
		return out
	for k in plan.step_index(t) + 1:
		if k < plan.steps.size() and not plan.steps[k].weights.is_empty():
			out = plan.steps[k].weights
	return out


## 칸 끝 숨 고르기 중인지 (다음 칸 at - breather ≤ t < 다음 칸 at).
func breathing(t: float) -> bool:
	if plan == null:
		return false
	var i := plan.step_index(t)
	if i + 1 >= plan.steps.size():
		return false
	var nxt := plan.steps[i + 1].at
	return plan.steps[i].breather > 0.0 and t >= nxt - plan.steps[i].breather and t < nxt


## 새 졸병 똑똑함 덤: 칸 값 + 마지막 칸 뒤 1분마다 smarts_per_min (smarts_max까지).
func smarts_at(t: float) -> int:
	var s := _cur(t)
	if s == null:
		return 0
	var add := s.smarts_add
	var last := plan.steps[plan.steps.size() - 1]
	if t >= last.at:
		add += int((t - last.at) / 60.0) * plan.smarts_per_min
	return mini(add, plan.smarts_max)


## 때가 된 동작들 (Act). 칸이 바뀌면 그 칸의 상황을, 마지막 칸 뒤엔 repeat_every마다 셋을 차례로.
func due(t: float) -> Array[int]:
	var out: Array[int] = []
	if plan == null or plan.steps.is_empty():
		return out
	var i := plan.step_index(t)
	while _step < i:
		_step += 1
		_queue(plan.steps[_step].event, plan.steps[_step].at)
		if _step == plan.steps.size() - 1:
			_next_repeat = plan.steps[_step].at + plan.repeat_every
	while t >= _next_repeat and plan.repeat_every > 0.0:
		_queue(REPEAT[_repeat_i % REPEAT.size()], _next_repeat)
		_repeat_i += 1
		_next_repeat += plan.repeat_every
	var keep: Array = []
	for p in _pending:
		if t >= float(p[0]):
			out.append(int(p[1]))
		else:
			keep.append(p)
	_pending = keep
	fired.append_array(out)
	return out


func _queue(ev: int, at: float) -> void:
	match ev:
		SurvivalStep.Event.LINE:
			_pending.append([at, Act.LINE])
		SurvivalStep.Event.SWEEP_RING:
			_pending.append([at, Act.WALL])
			_pending.append([at + plan.ring_delay, Act.RING])
		SurvivalStep.Event.TWIN_SWARM:
			_pending.append([at, Act.TWIN])
