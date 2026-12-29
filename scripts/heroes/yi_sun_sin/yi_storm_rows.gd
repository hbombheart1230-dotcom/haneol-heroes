class_name YiStormRows
extends RefCounted
## 칼바람 줄 쌓기의 계산 (순수·정적): 칼 시각표, 줄이 늦게 닿아 못 맞은 잔 칼의 이어 맞기 (BladeStormSkill에서 뗌, 400줄 규칙).


## 칼 n개의 시각(초, 첫 칼 0 ~ 막타 total): 잔 칼 간격은 accel.x → accel.y배로 고르게 변하고 막타 앞은 final_pause배, 전체를 total에 맞춘다.
static func cut_times(s: BladeStormSkill, n: int, total: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	if n < 2:
		return out
	var w := PackedFloat32Array()
	var fixed := s.final_pause_s > 0.0 and n > 2 and s.final_pause_s < total * 0.5
	for i in n - 1:
		var last := i == n - 2
		w.append(s.final_pause if last else lerpf(s.accel.x, s.accel.y, float(i) / maxf(n - 3, 1)))
	var sum := 0.0
	for i in w.size():
		if not (fixed and i == w.size() - 1):
			sum += w[i]
	var span := total - s.final_pause_s if fixed else total
	var t := 0.0
	for i in w.size():
		if fixed and i == w.size() - 1:
			t = total
		else:
			t += span * w[i] / (sum if fixed else sum)
		out.append(t)
	if not fixed:
		out[out.size() - 1] = total
	return out


## 줄 j가 다 그어진 뒤 또렷이 머무는 초 (37): 넓게 장부터는 두 줄 뒤가 그어질 때까지, 마지막 두 줄은 막타 직전까지 (늘 둘 이상 또렷이).
static func stay(s: BladeStormSkill, l: YiCrescentData, j: int, r: int, t: float, total: float, least: float) -> float:
	if s.radius < l.stay_from:
		return least
	var until := YiCrescentFx.row_time(l, j + 2, r, total, s) if j + 2 < r else total - l.stay_end
	return maxf(least, until - t)


## 그리는 줄 [시작, 끝]: 맞는 줄(YiCrescentFx._row)과 같되, 앞날이 화면 끝(seen)을 넘으면 모든 줄을 그 안에 고르게 (맞는 거리는 그대로).
static func on_screen(s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, j: int, r: int, seen: float) -> Array:
	var g := YiCrescentFx._row(s, l, center, dir, j, r)
	var half := deg_to_rad(s.cone_deg) * 0.5
	var front := cos(half) + 2.0 * sin(half) * (0.528 - sqrt(0.528 * 0.528 - 0.25))  # 줄 거리 1에 앞날이 나가는 거리 (crescent_rc의 처짐)
	var far := maxf((seen - l.seen_pad) / front, l.seen_min)
	if s.radius * l.row_far_k <= far:
		return [g[0], g[1]]
	var d := YiCrescentFx.row_d(s, l, dir, j, r)
	var near := minf(YiCrescentFx.row_d(s, l, dir, 0, r), far * 0.6)
	var u := float(j) / maxf(r - 1, 1)
	var k := lerpf(near, far, pow(u, l.wide_ease) if s.side_cuts > 0 else u) / maxf(d, 1.0)  # 번지는 바람: 줄이 많아 가까운 줄끼리 더 띄운다
	return [center + ((g[0] as Vector2) - center) * k, center + ((g[1] as Vector2) - center) * k]


## 긴 칼바람의 줄 j [시작, 끝, 휜 쪽]: 칼끝에서 부챗살처럼 조금씩 벌어져, 그때 맞는 거리까지 (화면 끝 안).
static func long_at(s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, j: int, r: int, t: float, total: float, seen: float) -> Array:
	var reach := 0.0  # 여기까지 그어진 가장 먼 줄
	for i in r:
		if YiCrescentFx.row_time(l, i, r, total, s) <= t + 0.001:
			reach = maxf(reach, YiCrescentFx.row_dist(s, l, i, r))
	var far := maxf(minf(reach, seen - l.seen_pad), l.long_from + l.long_min)
	var turn: float = deg_to_rad(l.long_turn) * [-1.0, 1.0, 0.0][j % 3]
	var side := dir.orthogonal() * -signf(turn) * l.long_from * 0.2
	return [center + dir * l.long_from + side, center + dir.rotated(turn) * far, 1.0 if j % 2 == 0 else -1.0]
