class_name SurvivalQueue
extends RefCounted
## 끝없는 싸움의 가상 대기줄 (순수 로직, 노드 없음): 앞으로 나올 졸병을 숫자로만 든다.
## 판 씨앗으로 고르므로 같은 씨앗 = 같은 차례·같은 자리. 되돌린 졸병은 줄 앞에 체력째로 들어가 다음 차례에 먼저 나온다.
## 처치 수는 노드가 아니라 여기서 센다 (on_killed). 되돌림은 처치가 아니다.

var killed: int = 0
var spawned: int = 0
var recalled: int = 0
var rolled: int = 0
## 지금 바퀴 (SurvivalSpawn, 재기 줄·기록: 몇 바퀴).
var at_round: int = -1
var elite_round: int = -1  ## 정예를 이미 낸 바퀴
## 고를 패가 처음 바닥난 판 시각 (초, 다 익힘). 아직이면 -1.
var cards_done_at: float = -1.0
## 측정 (BenchLoop): 세우기(instantiate·add_child) 걸린 시간 합·최대 (마이크로초), 이번 프레임 몫.
var spawn_us: int = 0
var spawn_us_max: int = 0
var frame_spawns: int = 0
var frame_spawn_us: int = 0
var frame_recalls: int = 0

## 지금 나오는 무리: 남은 수, 방향 (라디안), 가장자리 밖 거리 비율.
var pack_left: int = 0
var pack_angle: float = 0.0
var pack_frac: float = 0.0

var _rng := RandomNumberGenerator.new()
var _back: Array = []  # [[EnemyData, 체력], ...] 되돌린 졸병 (먼저 나온다)


func _init(run_seed: int = 0) -> void:
	_rng.seed = run_seed


## 다음 졸병 [EnemyData, 체력 (-1 = 가득)]. 되돌린 것이 먼저, 없으면 표에서 가중치로 새로. 표가 비면 [].
func next(table: Array, weights: PackedFloat32Array) -> Array:
	if not _back.is_empty():
		return _back.pop_front()
	var d := pick(table, weights)
	if d == null:
		return []
	rolled += 1
	return [d, -1]


## 꺼냈지만 못 세운 것을 줄 앞에 되돌린다 (센 것은 그대로).
func put_front(item: Array) -> void:
	if item.size() == 2:
		_back.push_front(item)


## 뒤처져 지운 졸병을 줄에 (체력째).
func give_back(d: EnemyData, hp: int) -> void:
	if d == null:
		return
	_back.append([d, hp])
	recalled += 1
	frame_recalls += 1


## 줄에 되돌아가 기다리는 졸병 자료들 (SurvivalLoad가 그 시트를 놓지 않게).
func back_data() -> Array:
	return _back.map(func(it: Array) -> Variant: return it[0])


func waiting_back() -> int:
	return _back.size()


func pick(table: Array, weights: PackedFloat32Array) -> EnemyData:
	if table.is_empty():
		return null
	var total := 0.0
	for i in table.size():
		total += weights[i] if i < weights.size() else 1.0
	var r := _rng.randf() * total
	for i in table.size():
		r -= weights[i] if i < weights.size() else 1.0
		if r < 0.0:
			return table[i] as EnemyData
	return table[table.size() - 1] as EnemyData


## 등장 방향 (라디안)과 가장자리 밖 거리 비율 (0~1).
func angle() -> float:
	return _rng.randf() * TAU


func frac() -> float:
	return _rng.randf()


## 다음 무리의 크기 (lo~hi)를 정하고 새 방향을 잡는다.
func start_pack(lo: int, hi: int) -> void:
	pack_left = _rng.randi_range(mini(lo, hi), maxi(lo, hi))
	pack_angle = angle()
	pack_frac = frac()


## 다음 무리가 몇일지 미리 (빈자리가 그만큼 나야 나온다): 씨앗을 쓰지 않게 작은 쪽으로.
static func pack_need(lo: int, hi: int) -> int:
	return maxi(mini(lo, hi), 1)


## 무리 안 흩어짐 (반지름 r 안의 점).
func scatter(r: float) -> Vector2:
	return Vector2.from_angle(_rng.randf() * TAU) * r * sqrt(_rng.randf())


func on_spawned(us: int) -> void:
	spawned += 1
	spawn_us += us
	spawn_us_max = maxi(spawn_us_max, us)
	frame_spawns += 1
	frame_spawn_us += us


func on_killed(_e: Enemy = null) -> void:
	killed += 1


## 측정 줄을 다음 프레임으로.
func next_frame() -> void:
	frame_spawns = 0
	frame_spawn_us = 0
	frame_recalls = 0
