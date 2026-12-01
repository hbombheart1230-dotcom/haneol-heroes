class_name CallQueue
extends RefCounted
## 부르기 공용 줄 (생성기마다 하나, EnemySpawner.call_queue): 우두머리급이 부르는 묶음(대형·광폭 부르기)이 한 순간에 몰려 서지 않게.
## 한 순간(burst_gap 안)에는 burst_max 묶음까지 바로, 나머지는 줄을 서서 burst_gap마다 burst_max씩 (CallQueueData).
## 버리지 않는다: 줄에 선 일은 차례가 오면 돈다 (일이 스스로 다시 확인하고 그만둘 수 있다 — 부른 이가 쓰러짐·구역 넘김).
## 생성기 tick이 굴린다 (시뮬도 생성기를 손으로 굴린다).

var data: CallQueueData
var _jobs: Array[Callable] = []
var _cool := 0.0
var _in_burst := 0
var _since := INF


func _init(p_data: CallQueueData = null) -> void:
	data = p_data if p_data else CallQueueData.get_default()


## 생성기의 줄 (없으면 만든다).
static func of(sp: EnemySpawner) -> CallQueue:
	if sp.call_queue == null:
		sp.call_queue = CallQueue.new()
	return sp.call_queue


## 묶음 하나를 부른다: 지금 자리가 있으면 바로, 아니면 줄 끝에.
func push(job: Callable) -> void:
	if _jobs.is_empty() and _can_run():
		_run(job)
	else:
		_jobs.append(job)


func pending() -> int:
	return _jobs.size()


func tick(delta: float) -> void:
	_cool = maxf(_cool - delta, 0.0)
	_since += delta
	while not _jobs.is_empty() and _can_run():
		_run(_jobs.pop_front())


func clear() -> void:
	_jobs.clear()


func _can_run() -> bool:
	return _cool <= 0.0


func _run(job: Callable) -> void:
	if _since > data.burst_gap:  # 앞 묶음에서 한참 지났으면 새 순간
		_in_burst = 0
	_since = 0.0
	_in_burst += 1
	if _in_burst >= maxi(data.burst_max, 1):
		_cool = data.burst_gap
		_in_burst = 0
	if job.is_valid():
		job.call()
