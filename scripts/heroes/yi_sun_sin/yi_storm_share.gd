class_name YiStormShare
extends RefCounted
## 칼바람 한 번의 잔 칼이 누구에게 닿고 얼마를 주나. 환영검기는 초승달이 닿는 때가 예전 박자와 달라, 칼마다 같은 몫이면 먼 적과 비스듬한 적이 덜 맞는다 (400px에서 -28%).
## 그래서 예전 박자의 칼을 그림 없이 함께 돌려, 그 칼이 닿은 만큼만 빚으로 적고 새 줄이 닿을 때 갚는다. 적이 움직여도 예전 칼 하나를 두 번 받지 않고,
## 한 번에 들어가는 크기도 예전 칼 그대로라 갑옷·표식의 반올림이 달라지지 않는다. 환영검기가 없으면 칼마다 한 번.
## 줄이 덮은 띠는 시전마다 줄마다 한 번만 만든다 (적마다·칼마다 다시 만들지 않게).

var s: BladeStormSkill
var center: Vector2
var dir: Vector2
var n: int
var charge: float
var _hulls: Array[PackedVector2Array] = []  ## 줄 j까지 그어진 띠
var _row_at := PackedInt32Array()  ## 칼 k 때 그어진 마지막 줄 (없으면 -1)
var _old: YiStormShare  ## 환영검기를 뺀 같은 칼바람 (처음 물을 때 한 번만)
var _owed := {}  ## 적 번호 → 아직 안 갚은 예전 칼 수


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


## 잔 칼 k번째: 예전 박자로 이때쯤 지나간 칼이 이 적에게 닿았으면 (지금 자리로) 그만큼 빚으로 적는다. 닿는 끝 안의 적마다 칼마다 부른다.
func owe(en: Enemy, k: int) -> void:
	if YiStormBurst.of(s) == null:
		return
	if _old == null:
		var was := s.duplicate() as BladeStormSkill
		was.look = s.look.duplicate() as BladeStormLook
		was.look.burst = null
		_old = YiStormShare.new(was, center, dir, charge, was.cut_count(charge), YiFinalWave.hit_total(was, was.cut_total(charge)))
	var id := en.get_instance_id()
	for j in range(old_at(k, n - 1, _old.n - 1), old_at(k + 1, n - 1, _old.n - 1)):
		if _old.reaches(en, j):
			_owed[id] = int(_owed.get(id, 0)) + 1


## 순수: 잔 칼 k번째(모두 now개)가 맡는 예전 칼의 시작 번호 (모두 was개를 고르게, 첫 칼은 첫 칼이 맡는다).
static func old_at(k: int, now: int, was: int) -> int:
	return (k * was + now - 1) / now


## 새 줄이 닿았다: 밀린 빚을 모두 갚는다 (환영검기가 없으면 늘 한 번). 대장·중장은 예전처럼 칼마다 따로 쳐 갑옷에서 깎이는 셈이 그대로이고, 졸병은 한 숫자로 모은다.
func pay(ctx: SkillContext, en: Enemy, small: int, stop: bool) -> bool:
	var id := en.get_instance_id()
	var owed := int(_owed.get(id, 0)) if YiStormBurst.of(s) else 1
	_owed.erase(id)
	var apart := owed if CritterSwat.is_boss_tier(en) else mini(owed, 1)
	var ok := false
	for i in apart:
		if ctx.hit(en, small * owed / apart, stop and i == 0, HitReaction.Power.LIGHT):
			ok = true
	return ok


## 막타 바로 앞: 새 줄이 그 뒤로 안 닿은 자리의 남은 빚.
func settle(ctx: SkillContext, en: Enemy, small: int) -> void:
	if YiStormBurst.of(s):
		pay(ctx, en, small, false)


## 잔 칼 k번째가 지금 자리의 이 적에게 닿는가 (몸 앞은 칼마다, 그 너머는 줄이 덮은 띠).
func reaches(en: Enemy, k: int) -> bool:
	var ep := en.global_position
	return s.in_cone(center, dir, ep) and ep.distance_to(center) <= s.look.crescent.hit_dist(s.is_line()) or touches(en, k)
