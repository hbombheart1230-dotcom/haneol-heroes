class_name YiStormShare
extends RefCounted
## 칼바람 한 번의 잔 칼이 누구에게 닿고 얼마를 주나. 환영검기는 초승달이 닿는 때가 예전 박자와 달라, 칼마다 같은 몫이면 먼 적과 비스듬한 적이 덜 맞는다 (400px에서 -28%).
## 그래서 적이 처음 맞는 칼에 그 자리가 예전 박자로 맞았을 만큼을 정하고, 그 자리에 닿을 칼들에 고르게 나눈다. 환영검기가 없으면 칼마다 small 그대로.
## 줄이 덮은 띠는 시전마다 줄마다 한 번만 만든다 (적마다·칼마다 다시 만들지 않게).

var s: BladeStormSkill
var center: Vector2
var dir: Vector2
var n: int
var charge: float
var _hulls: Array[PackedVector2Array] = []  ## 줄 j까지 그어진 띠
var _row_at := PackedInt32Array()  ## 칼 k 때 그어진 마지막 줄 (없으면 -1)
var _old: YiStormShare  ## 환영검기를 뺀 같은 칼바람 (처음 물을 때 한 번만)
var _seen := {}  ## 적 번호 → [칼 k까지 앞서 닿는 칼 수(k마다), 닿는 칼 수, 예전 박자로 맞는 잔 칼 수]


func _init(p_s: BladeStormSkill, at: Vector2, d: Vector2, c: float, cuts: int, sec: float) -> void:
	s = p_s
	center = at
	dir = d
	charge = c
	n = cuts
	if s.look == null or s.look.crescent == null or n < 3:
		return
	var r := YiCrescentFx.rows(s, n, sec)
	_hulls.resize(r)
	var times := s.cut_times(n, sec)
	var ends := range(r).map(func(j: int) -> float: return YiCrescentFx.row_time(s.look.crescent, j, r, sec, s))
	for k in n:
		var last := -1
		for j in r:
			if ends[j] <= times[k] + 0.001:
				last = j
		_row_at.append(last)


## 잔 칼 k번째에 보이는 줄들이 덮은 띠에 이 적이 닿는가.
func touches(en: Enemy, k: int) -> bool:
	return _row_at[k] >= 0 and YiStormRows.in_hull(_hull(_row_at[k]), en.global_position, SkillContext.edge_of(en))


func _hull(j: int) -> PackedVector2Array:
	if _hulls[j].is_empty():
		_hulls[j] = YiStormRows.row_hull(s, center, dir, _hulls.size(), j)
	return _hulls[j]


## 이 적이 잔 칼 k번째에 받는 피해 (small = 예전 칼 하나의 피해). 늦게 걸어 들어온 적은 놓친 칼의 몫을 잃는다.
func part(en: Enemy, small: int, k: int) -> int:
	if YiStormBurst.of(s) == null:
		return small
	var id := en.get_instance_id()
	if not _seen.has(id):
		_seen[id] = _plan(en)
	var plan: Array = _seen[id]
	var all := maxi(plan[1], 1)
	return YiStormBurst.part(small, plan[2], mini(plan[0][k], all - 1), all + 1)


## 막타가 함께 갚는 몫: 예전 박자의 줄은 스쳤지만 환영검기의 줄은 한 번도 안 닿는 먼 끝자리.
func missed(en: Enemy, small: int) -> int:
	if YiStormBurst.of(s) == null or _seen.has(en.get_instance_id()):
		return 0
	var plan := _plan(en)
	return small * int(plan[2]) if plan[1] == 0 else 0


func _plan(en: Enemy) -> Array:
	if _old == null:
		var was := s.duplicate() as BladeStormSkill
		was.look = s.look.duplicate() as BladeStormLook
		was.look.burst = null
		_old = YiStormShare.new(was, center, dir, charge, was.cut_count(charge), YiFinalWave.hit_total(was, was.cut_total(charge)))
	var before := PackedInt32Array()
	var sum := 0
	for on in cuts_on(en):
		before.append(sum)
		sum += int(on)
	return [before, sum, _old.cuts_on(en).count(true)]


## 지금 자리에 그대로 서 있는 적에게 잔 칼 0 ~ n - 2가 닿는지 (줄마다 한 번만 견준다).
func cuts_on(en: Enemy) -> Array:
	var ep := en.global_position
	var out := []
	out.resize(n - 1)
	out.fill(s.in_cone(center, dir, ep) and ep.distance_to(center) <= s.look.crescent.hit_dist(s.is_line()))
	if out[0]:
		return out
	for k in n - 1:
		out[k] = out[k - 1] if k > 0 and _row_at[k] == _row_at[k - 1] else touches(en, k)
	return out
