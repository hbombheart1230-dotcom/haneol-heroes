class_name YiStormBurst
extends RefCounted
## 칼바람 환영검기의 계산 (순수·정적, 값은 YiStormBurstData): 잔 칼을 세 묶음으로 몰아치고 묶음 사이 짧게 쉰 뒤 막타,
## 초승달도 묶음마다 나눠 긋고 검기마다 반대쪽 환영 획이 뒤따른다. 각도·폭·총 피해는 그대로.


static var _key := []
static var _times := PackedFloat32Array()


## 이 칼바람이 쓰는 환영검기 값 (없으면 null = 예전 박자): 외줄기와 붓획 초승달이 없는 판은 쓰지 않는다.
static func of(s: BladeStormSkill) -> YiStormBurstData:
	return s.look.burst if s != null and s.look != null and s.look.burst != null and not s.is_line() and YiFinalWave.on(s) else null


## 모은 만큼 칼 수 x~y, 칼질 총 시간 배율.
static func cuts(s: BladeStormSkill) -> Vector2i:
	var d := of(s)
	return d.cuts if d else s.cuts


static func time_k(s: BladeStormSkill) -> float:
	var d := of(s)
	return d.time_k if d else 1.0


## count개를 세 묶음으로.
static func split(count: int, share: PackedFloat32Array) -> Array[int]:
	var sum := share[0] + share[1] + share[2]
	var a := maxi(roundi(count * share[0] / sum), 1)
	var b := maxi(roundi(count * share[1] / sum), 1)
	return [a, b, maxi(count - a - b, 1)]


## 칼 n개의 시각 (첫 칼 0 ~ 막타 total).
static func times(d: YiStormBurstData, n: int, total: float) -> PackedFloat32Array:
	var key := [d, n, total]
	if _key != key:  # 한 시전에서 적마다·칼마다 다시 묻는다: 같은 것이면 한 번만 셈한다
		_key = key
		_times = _all_times(d, n, total)
	return _times


static func _all_times(d: YiStormBurstData, n: int, total: float) -> PackedFloat32Array:
	var g := split(n - 1, d.cut_share)
	var w := 0.0
	for i in 3:
		w += (g[i] - 1) * d.gap_k[i]
	var unit := total * (1.0 - d.rest * 2.0 - d.last_rest) / maxf(w, 0.01)
	var out := PackedFloat32Array()
	var t := 0.0
	for i in 3:
		for j in g[i]:
			out.append(t)
			t += unit * d.gap_k[i] if j < g[i] - 1 else d.rest * total
	out.append(total)
	return out


## 막타 때 total인 칼질의 칼 수 (BladeStormSkill.cut_count를 시간에서 거꾸로).
static func count_at(d: YiStormBurstData, s: BladeStormSkill, total: float) -> int:
	var more := maxi(s.extra_cuts, 0)
	var span := (total + s.look.crescent.finale_early - more * s.extra_cut_time) / maxf(d.time_k, 0.01)
	return maxi(roundi(lerpf(d.cuts.x, d.cuts.y, clampf(inverse_lerp(s.cut_time.x, s.cut_time.y, span), 0.0, 1.0))), 5) + more


## 초승달 j번째(모두 r개)가 다 그어지는 때: 제 묶음의 칼질 안에 고르게, 묶음의 마지막 칼에 마지막 초승달.
static func row_time(d: YiStormBurstData, s: BladeStormSkill, j: int, r: int, total: float) -> float:
	var n := count_at(d, s, total)
	var at := times(d, n, total)
	var g := split(n - 1, d.cut_share)
	var q := split(r, d.row_share)
	var first := 0
	for i in 3:
		if j < q[i] or i == 2:
			return lerpf(at[first], at[first + g[i] - 1], float(mini(j, q[i] - 1) + 1) / q[i])
		j -= q[i]
		first += g[i]
	return total


## 모은 칸 step의 초승달 수.
static func rows(d: YiStormBurstData, s: BladeStormSkill, step: int) -> int:
	return d.rows[clampi(step, 0, d.rows.size() - 1)] + maxi(s.extra_cuts, 0) / 3


## 몸 휘두름 수: 당김(room초 뒤)까지 step_min 간격으로 들어가는 만큼, 많아야 swings + 패 몫.
static func swings(d: YiStormBurstData, s: BladeStormSkill, room: float) -> int:
	return clampi(floori(room / maxf(d.step_min, 0.01) + 0.001) + 1, 2, d.swings + maxi(s.extra_cuts, 0) / 2)


## [잔 칼 하나, 큰 칼, 잔 칼 수]의 피해 셈: 늘 예전 칼 수로. 칼 수가 늘면 한 칼 피해는 그대로 (패 v4 '잔칼'이 정말 한 번 더 맞게), 큰 칼은 원래 몫 그대로 (12-25 검토).
## 환영검기는 이 잔 칼 피해의 합을 적마다 제 칼 수로 나눠 친다 (YiStormShare).
static func shares(s: BladeStormSkill, dmg: int, k: float, n: int) -> Vector3i:
	var more := maxi(s.extra_cuts, 0)
	var old := n - more if of(s) == null else maxi(roundi(lerpf(s.cuts.x, s.cuts.y, k)), 2)
	var small := maxi(roundi(dmg * (1.0 - s.final_share) / float(maxi(old - 1, 1))), 1)
	return Vector3i(small, maxi(dmg - small * (old - 1), 1), old - 1 + more)


## 잔 칼 n - 1개 가운데 k번째(0부터)의 몫: small짜리 pool번을 고르게 나눈다. 다 맞으면 합이 small × pool 그대로 (칼마다 반올림해 잃지 않는다).
static func part(small: int, pool: int, k: int, n: int) -> int:
	var sum := small * pool
	var m := n - 1
	return (sum * (k + 1) + m - 1) / m - (sum * k + m - 1) / m  # 올림: 작은 합도 첫 칼부터 들어간다, 모자라면 0인 칼이 있다


## 잔 칼마다 졸병을 묶는 초: 묶음 사이 쉼과 막타 앞 쉼에도 풀리지 않게.
static func hold(s: BladeStormSkill, gap: float, n: int) -> float:
	var d := of(s)
	return maxf(gap * s.hold_gaps, maxf(d.rest, d.last_rest) * gap * (n - 1) + d.hold_more) if d else gap * s.hold_gaps


## 몸 동작 자료를 빠르게 (막타 당김은 그대로).
static func quicken(d: YiStormBurstData, m: BodyMotionData) -> void:
	m.blink_speed = d.speed
	m.blink_ghost_life = d.ghost_life
	m.streak_time = d.streak_time


## 검기 j를 바로 뒤따라 반대쪽에서 비껴 긋는 환영 획 (그림만, 본 획보다 작아 맞는 자리 안).
static func echo(d: YiStormBurstData, ctx: SkillContext, s: BladeStormSkill, sw: SwingStripData, center: Vector2, mid: Vector2, fwd: Vector2, sgn: float, size: Vector3, j: int, t: float) -> void:
	var turn := deg_to_rad(d.echo_deg) * (1.0 if j % 2 == 0 else -1.0)
	var at := center + (mid - center).rotated(turn) * d.echo_k
	var z := size * d.echo_k
	YiCrescentFx._at(ctx, sw.peak_t(), t + d.echo_late, func(_parent: Node, age: float) -> void:
		var n := YiStormStrokes.crescent(ctx, s, sw, at, fwd.rotated(turn * 1.6), -sgn, z.x, z.y, z.z)
		if n:
			n.cres_seed = 31 + j
			n._t = age)
