class_name CallQueue
extends RefCounted
## 부르기 공용 줄 (생성기마다 하나, EnemySpawner.call_queue): 우두머리급이 부르는 묶음(대형·광폭 부르기)이 한 순간에 몰려 서지 않게.
## 한 순간(burst_gap 안)에는 burst_max 묶음까지 바로, 나머지는 줄을 서서 burst_gap마다 burst_max씩 (CallQueueData).
## 버리지 않는다: 줄에 선 일은 차례가 오면 돈다 (일이 스스로 다시 확인하고 그만둘 수 있다 — 부른 이가 쓰러짐·구역 넘김).
## 일(Callable)은 bool을 돌려준다: true = 끝남(섰거나 버림), false = 지금은 안 됨(잠깐 막힘) → 줄 앞에 그대로 두고 몫을 쓰지 않는다.
## 생성기 tick이 굴린다 (시뮬도 생성기를 손으로 굴린다).

var data: CallQueueData
var _jobs: Array[Callable] = []
var _cool := 0.0
var _in_burst := 0
var _since := INF
var _formed := false  # 지금 도는 일이 대형을 세웠다
var _rest_formation := false  # 지금 쉬는 까닭이 앞 대형
var _rest_extra := 0.0  # 지금 도는 일이 끝난 뒤 더 쉴 초 (rest_after)
## 참이면 지금은 줄을 세우지 않는다 (보스 틀 큰 수·필살 동안, BossFairGate.crowd_held). 비면 없음. 버리지 않고 기다린다.
var hold: Callable


func _init(p_data: CallQueueData = null) -> void:
	data = p_data if p_data else CallQueueData.get_default()


## 생성기의 줄 (없으면 만든다).
static func of(sp: EnemySpawner) -> CallQueue:
	if sp.call_queue == null:
		sp.call_queue = CallQueue.new()
		sp.call_queue.hold = BossFairGate.crowd_held.bind(sp)
	return sp.call_queue


## 묶음 하나를 부른다: 지금 자리가 있으면 바로 (안 되면 줄 앞에), 아니면 줄 끝에.
func push(job: Callable) -> void:
	_jobs.append(job)
	if _jobs.size() == 1:
		_flush()


## 줄의 일이 대형을 세웠다고 알린다: 이 순간은 여기서 닫는다 (CallQueueData.formation_alone).
func formation_stood() -> void:
	_formed = data.formation_alone


## 앞에 선 대형 때문에 쉬는 중: 지금 넣는 묶음은 이 규칙이 없었으면 바로 섰을 수 있다.
func resting_for_formation() -> bool:
	return _rest_formation and _cool > 0.0


## 지금 도는 일이 끝나면 줄을 적어도 seconds초 쉰다 (보스 틀 무리 물결 사이, BossFrameCalls).
func rest_after(seconds: float) -> void:
	_rest_extra = maxf(_rest_extra, seconds)


## 앞 묶음이 끝난 뒤 지난 초 (없었으면 INF).
func since() -> float:
	return _since


func pending() -> int:
	return _jobs.size()


func tick(delta: float) -> void:
	_cool = maxf(_cool - delta, 0.0)
	_since += delta
	_flush()


## 앞에서부터 차례가 되는 만큼. 앞의 일이 '지금은 안 됨'이면 멈춘다 (차례를 지킨다).
func _flush() -> void:
	while not _jobs.is_empty() and _can_run():
		var job: Callable = _jobs[0]
		_formed = false  # 줄 밖에서 알린 것은 버린다
		_rest_extra = 0.0
		if job.is_valid() and not bool(job.call()):
			return
		_jobs.pop_front()
		_count()


func clear() -> void:
	_jobs.clear()


func _can_run() -> bool:
	return _cool <= 0.0 and not (hold.is_valid() and bool(hold.call()))


## 한 묶음이 끝났다 (섰거나 버림): 이 순간 몫을 하나 쓴다.
func _count() -> void:
	if _since > data.burst_gap:  # 앞 묶음에서 한참 지났으면 새 순간
		_in_burst = 0
	_since = 0.0
	_in_burst += 1
	_rest_formation = _formed
	if _formed or _in_burst >= maxi(data.burst_max, 1):
		_cool = data.burst_gap
		_in_burst = 0
	if _rest_extra > 0.0:
		_cool = maxf(_cool, _rest_extra)
		_in_burst = 0
		_rest_extra = 0.0
