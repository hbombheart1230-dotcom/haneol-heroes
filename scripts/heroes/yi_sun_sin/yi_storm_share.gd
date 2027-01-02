class_name YiStormShare
extends RefCounted
## 칼바람 한 번의 잔 칼 피해를 적마다 나누는 셈. 환영검기는 초승달이 닿는 때가 예전 박자와 달라, 칼마다 같은 몫이면 먼 적이 덜 맞는다 (400px에서 -28%).
## 그래서 적이 처음 맞는 칼에 그 자리가 예전 박자로 맞았을 만큼을 정하고, 남은 칼에 고르게 나눈다. 환영검기가 없으면 칼마다 small 그대로.

var s: BladeStormSkill
var center: Vector2
var dir: Vector2
var n: int
var total: float
var charge: float
var _old: BladeStormSkill  ## 환영검기를 뺀 같은 칼바람 (처음 물을 때 한 번만)
var _old_n := 0
var _old_total := 0.0
var _seen := {}  ## 적 번호 → [처음 닿는 칼, 예전 박자로 맞는 잔 칼 수]


func _init(p_s: BladeStormSkill, at: Vector2, d: Vector2, c: float, cuts: int, sec: float) -> void:
	s = p_s
	center = at
	dir = d
	charge = c
	n = cuts
	total = sec


## 이 적이 잔 칼 k번째에 받는 피해 (small = 예전 칼 하나의 피해).
func part(en: Enemy, small: int, k: int) -> int:
	if YiStormBurst.of(s) == null:
		return small
	var id := en.get_instance_id()
	if not _seen.has(id):
		_seen[id] = _plan(en, k)
	var from: int = _seen[id][0]
	return YiStormBurst.part(small, _seen[id][1], k - from, n - from)


func _plan(en: Enemy, k: int) -> Array:
	if _old == null:
		_old = s.duplicate() as BladeStormSkill
		_old.look = s.look.duplicate() as BladeStormLook
		_old.look.burst = null
		_old_n = _old.cut_count(charge)
		_old_total = YiFinalWave.hit_total(_old, _old.cut_total(charge))
	return [mini(first_cut(s, center, dir, n, total, en), k), _old_n - 1 - first_cut(_old, center, dir, _old_n, _old_total, en)]  # 늦게 걸어 들어온 적은 놓친 칼의 몫을 잃는다 (from은 그 자리에 서 있었을 때의 첫 칼)


## 그 자리에 서 있는 적에게 처음 닿는 잔 칼 (안 닿으면 막타 번호 n - 1). 초승달은 갈수록 넓게 덮으므로 반씩 좁혀 찾는다.
static func first_cut(x: BladeStormSkill, at: Vector2, d: Vector2, cuts: int, sec: float, en: Enemy) -> int:
	var ep := en.global_position
	if x.in_cone(at, d, ep) and ep.distance_to(at) <= x.look.crescent.hit_dist(x.is_line()):
		return 0
	var l := x.look.crescent
	var r := YiCrescentFx.rows(x, cuts, sec)
	var lo := 0
	var hi := r
	while lo < hi:
		var j := (lo + hi) / 2
		if YiCrescentFx.touches_rows(x, at, d, cuts, sec, YiCrescentFx.row_time(l, j, r, sec, x), ep, SkillContext.edge_of(en)):
			hi = j
		else:
			lo = j + 1
	if lo >= r:
		return cuts - 1
	var t := YiCrescentFx.row_time(l, lo, r, sec, x) - 0.001
	var times := x.cut_times(cuts, sec)
	for k in cuts - 1:
		if times[k] >= t:
			return k
	return cuts - 1
