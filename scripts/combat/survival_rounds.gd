class_name SurvivalRounds
extends RefCounted
## 끝없는 바퀴 (순수 로직, 노드 없음): 판 씨앗으로 바퀴마다 졸병 종류·상황을 섞어 뽑고, 시각에서 바퀴·숨 고르기·때가 된 상황을 낸다.
## 같은 씨앗 = 같은 바퀴 차례 (뽑기는 바퀴 순서대로라 언제 물어도 같다). 직전 바퀴와 같은 조합은 다시 뽑는다.
## 졸병·대형은 경로(String)로만 다룬다 — 읽기는 SurvivalLoad.

enum Act { LINE, WALL, RING, SWARM, TWIN }
const EASY_ACTS := [Act.WALL, Act.SWARM]
const ALL_ACTS := [Act.LINE, Act.WALL, Act.RING, Act.SWARM, Act.TWIN]
const REROLLS := 8

var d: SurvivalData
var fired: Array[int] = []  # 낸 상황 (시험·재기 줄)
var _rng := RandomNumberGenerator.new()
var _rounds: Array = []  # 바퀴마다 {kinds, acts, formation, sig}
var _scheduled := -1
var _pending: Array = []  # [시각, Act, 바퀴]


func _init(data: SurvivalData, run_seed: int) -> void:
	d = data
	_rng.seed = run_seed + 7919  # 줄(SurvivalQueue)과 다른 흐름


func index_at(t: float) -> int:
	return maxi(int(t / maxf(d.round_time, 1.0)), 0)


func breathing(t: float) -> bool:
	return t - index_at(t) * d.round_time >= d.round_time - d.breather


## 바퀴 k: {"kinds": Array[String] 경로, "acts": Array[int], "formation": String 경로 (없으면 ""), "elite": String 경로 (없으면 ""), "sig": String}.
func round_at(k: int) -> Dictionary:
	while _rounds.size() <= k:
		_rounds.append(_make(_rounds.size()))
	return _rounds[k]


func hp(k: int) -> float:
	return d.hp_start * pow(d.hp_growth, k)


func damage(k: int) -> float:
	return d.damage_start * pow(d.damage_growth, k)


func speed(k: int) -> float:
	return pow(d.speed_growth, k)


## 때가 된 상황들 [[Act, 바퀴], …] (바퀴가 열리면 그 바퀴 상황을 event_at부터 event_gap 간격으로 잡아 둔다).
func due(t: float) -> Array:
	var k := index_at(t)
	while _scheduled < k:
		_scheduled += 1
		var acts: Array = round_at(_scheduled)["acts"]
		for j in acts.size():
			_pending.append([_scheduled * d.round_time + d.event_at + j * d.event_gap, acts[j], _scheduled])
	var out: Array = []
	var keep: Array = []
	for p in _pending:
		if t >= float(p[0]):
			out.append([int(p[1]), int(p[2])])
			fired.append(int(p[1]))
		else:
			keep.append(p)
	_pending = keep
	return out


func _make(k: int) -> Dictionary:
	var easy := k < d.easy_rounds
	var pool: Array = Array(d.easy_pool if easy and not d.easy_pool.is_empty() else d.pool)
	var prev: String = _rounds[k - 1]["sig"] if k > 0 else ""
	var r := {}
	for _i in REROLLS:
		r = _roll(pool, EASY_ACTS if easy else ALL_ACTS, d.events_at(k))
		if r["sig"] != prev:
			break
	r["elite"] = String(d.elites[_rng.randi_range(0, d.elites.size() - 1)]) if d.elites_at(k) > 0 else ""  # 정예 한 종류 (그냥 무작위)
	r["element"] = d.element_of(r["elite"])  # 그 정예의 제 전장 원소
	return r


func _roll(pool: Array, acts_from: Array, n_acts: int) -> Dictionary:
	var kinds: Array[String] = []
	for e in _pick(pool, d.kinds_per_round):
		kinds.append(String(e))
	var acts: Array[int] = []
	for a in _pick(acts_from, n_acts):
		acts.append(int(a))
	var form := ""
	if acts.has(Act.LINE) and not d.formations.is_empty():
		form = d.formations[_rng.randi_range(0, d.formations.size() - 1)]
	var ids: Array = Array(kinds)
	ids.sort()
	var sorted_acts := acts.duplicate()
	sorted_acts.sort()
	return {"kinds": kinds, "acts": acts, "formation": form, "sig": "%s|%s" % [",".join(ids), str(sorted_acts)]}


## 서로 다른 n개 (모자라면 있는 만큼), 판 난수로 섞어서.
func _pick(from: Array, n: int) -> Array:
	var bag := from.filter(func(x: Variant) -> bool: return x != null and str(x) != "")
	for i in range(bag.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp: Variant = bag[i]
		bag[i] = bag[j]
		bag[j] = tmp
	return bag.slice(0, mini(n, bag.size()))
