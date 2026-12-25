class_name WaveRunner
extends RefCounted
## 물결 진행 (순수 로직, 하데스식): 숨 고르기 → 물결 (먼저 first_count, 남은 적이 next_when_left 이하일 때 이어서;
## refill_each면 물결 상한까지 채우고 한 마리 죽을 때마다 한 마리)
## → 다 죽으면 물결 끝 → … → 마지막 물결 뒤 보스. 강화 고르는 동안(hold)은 다음 물결을 기다린다.

enum Phase { GAP, RUN, BOSS_WAIT, BOSS }
enum Event { NONE, CLEARED, BOSS }

var data: WaveSetData
var index: int = -1
var phase: Phase = Phase.GAP
## 이번 물결에서 아직 안 나온 적 (null = 정예).
var _queue: Array = []
## 똑똑함 단계 (EnemySpawner.difficulty_level = SmartsLadder): WaveData.smarts_formations를 켠다.
var smarts: int = 0
var _budget: int = 0
## 물결의 숨 (WaveData.tide): 밀물로 나눠 내는 물결만, 없으면 null.
var tide: WaveTide
var _timer: float = 0.0
var _stagger: float = 0.0


func _init(p_data: WaveSetData, first_delay: float = 0.5) -> void:
	data = p_data
	_timer = first_delay


func is_fighting() -> bool:
	return phase == Phase.RUN


## 지금 물결 번호 (1부터, 물결 전 0): 적 성질·무대 장치가 보는 값. 골라 짠 판은 원래 번호 (WaveData.number).
func number() -> int:
	if index < 0 or index >= data.waves.size():
		return index + 1
	if phase == Phase.BOSS and data.boss_number > 0:
		return data.boss_number
	return data.waves[index].number if data.waves[index].number > 0 else index + 1


func is_last() -> bool:
	return index >= data.waves.size() - 1


## alive = 살아 있는 적 + 예고 중인 자리. hold = 강화 고르는 중.
func tick(delta: float, alive: int, hold: bool) -> Event:
	_stagger = maxf(_stagger - delta, 0.0)
	if tide:
		tide.tick(delta)
	match phase:
		Phase.GAP:
			if not hold:
				_timer -= delta
				if _timer <= 0.0:
					_start(index + 1)
		Phase.RUN:
			if _queue.is_empty() and alive <= 0:
				if is_last():
					phase = Phase.BOSS_WAIT
					_timer = data.boss_delay
				else:
					phase = Phase.GAP
					_timer = data.gap_time
				return Event.CLEARED
			if _budget <= 0 and not _queue.is_empty() and alive <= data.next_when_left:
				_budget = mini(maxi(data.waves[index].first_count, 1), _queue.size())
		Phase.BOSS_WAIT:
			if not hold:
				_timer -= delta
				if _timer <= 0.0:
					phase = Phase.BOSS
					return Event.BOSS
	return Event.NONE


## 지금 내보낼 적 하나: [EnemyData] (null이면 정예), 없으면 빈 배열. cap = 화면 최대 (난이도 추가 포함).
func next_spawn(alive: int, cap: int) -> Array:
	if phase != Phase.RUN or _queue.is_empty() or _stagger > 0.0 or alive >= wave_cap(cap):
		return []
	var w: WaveData = data.waves[index]
	if _queue[0] == null and w.elite_when_left >= 0 and alive > w.elite_when_left:
		return []  # 중간 보스는 잡몹이 줄어든 뒤
	if tide and not tide.may(_queue[0], alive):
		return []  # 물결의 숨: 다음 밀물·정점의 대형은 때가 되면
	if _queue[0] is FormationData:
		var f := _queue[0] as FormationData
		if f.when_left >= 0 and alive > f.when_left:
			return []  # 이 대형은 물결 잡몹이 줄어든 뒤 (1물결 첫 대형)
		if alive + mini(f.count, wave_cap(cap)) > wave_cap(cap):
			return []  # 대형은 한꺼번에 count명: 동시 상한 안에 다 들어갈 자리가 날 때까지 기다린다
	elif tide == null and alive > 0 and alive + 1 + _reserve_ahead(wave_cap(cap)) > wave_cap(cap):
		return []  # 곧 나올 대형 몫을 남겨 둔다 (차례가 오면 기다림 없이 바로 서게)
	if tide:
		tide.take(_queue[0])
	elif not data.refill_each:
		if _budget <= 0:
			return []
		_budget -= 1
	_stagger = data.spawn_stagger
	spawned_in_wave += 1
	return [_queue.pop_front()]


## 이번 물결에서 내보낸 수 (대형·정예 포함). 첫 무리 = first_count까지 (SpawnEntry: 솟아오름).
var spawned_in_wave: int = 0


## 방금 내보낸 적이 이번 물결 첫 무리인지.
func in_first_group() -> bool:
	if index < 0 or index >= data.waves.size():
		return true
	if tide:
		return tide.index <= 0  # 첫 밀물
	return spawned_in_wave <= maxi(data.waves[index].first_count, 1)


## 이번 물결의 중간 우두머리 무리 (비면 무대 정예 하나).
func elite_group() -> Array:
	if index < 0 or index >= data.waves.size():
		return []
	return data.waves[index].elite_group


## 지금(방금 깬) 물결이 중간 우두머리 물결인지 (정예·무리).
func is_elite_wave() -> bool:
	if index < 0 or index >= data.waves.size():
		return false
	var w: WaveData = data.waves[index]
	return w.elite_last or not w.elite_group.is_empty()


## 이번 물결의 화면 최대: 물결 값(있으면) + 난이도 추가분 (cap − 무대 기본 최대), cap을 넘지 않게.
func wave_cap(cap: int) -> int:
	if index < 0 or index >= data.waves.size():
		return cap
	var w: WaveData = data.waves[index]
	var add := maxi(data.alive_cap_add, 0)  # 밀도 변형: 물결 값과 무대 상한에 같이
	return cap + add if w.max_alive <= 0 else mini(cap + add, w.max_alive + add + maxi(cap - data.max_alive, 0))


## 대장 바로 (시험판, BossRush): 물결을 건너 우두머리 기다림으로.
func jump_to_boss() -> void:
	_queue = []
	tide = null
	_budget = 0
	index = data.waves.size() - 1
	phase = Phase.BOSS_WAIT
	_timer = data.boss_delay


func _start(i: int) -> void:
	spawned_in_wave = 0
	if i >= data.waves.size():
		phase = Phase.BOSS_WAIT
		_timer = data.boss_delay
		return
	index = i
	phase = Phase.RUN
	var w: WaveData = data.waves[i]
	_queue = []  # 타입 없는 배열에 옮긴다 (떼가 아닌 물결은 Array[EnemyData] 복사본이라 대형을 끼울 수 없다)
	_queue.append_array(WaveSwarm.expand(w.enemies, data.melee_count_mult if w.swarm else 1.0))
	var forms := w.formations_at(smarts)
	for k in forms.size():
		forms[k].append(k)
	forms.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1] or (a[1] == b[1] and a[2] < b[2]))  # 자리 순, 같은 자리는 원래 순서
	for k in range(forms.size() - 1, -1, -1):  # 대형 묶음을 차례 자리에 (뒤에서부터 넣어 앞 자리가 밀리지 않게)
		_queue.insert(clampi(int(forms[k][1]), 0, _queue.size()), forms[k][0])
	if w.elite_last:
		_queue.append(null)
	tide = null
	if w.tide > 0:
		var laid := WaveTide.arrange(_queue, w.tide)
		if not (laid[1] as PackedInt32Array).is_empty():  # 졸병이 없는 물결(적장 사냥)은 그대로
			_queue = laid[0]
			tide = WaveTide.new(data, laid[1])
	_budget = mini(maxi(w.lead_count if w.lead_count > 0 else w.first_count, 1), _queue.size())


## 차례 앞쪽 RESERVE_LOOKAHEAD칸 안에 (근접을 다 잡은 뒤 나오는 대형 말고) 대형이 있으면 그 몫 (없으면 0).
const RESERVE_LOOKAHEAD := 3
func _reserve_ahead(cap: int) -> int:
	for k in mini(RESERVE_LOOKAHEAD, _queue.size()):
		var f := _queue[k] as FormationData if _queue[k] is FormationData else null
		if f and f.when_left < 0:
			return mini(f.count, cap)
	return 0
