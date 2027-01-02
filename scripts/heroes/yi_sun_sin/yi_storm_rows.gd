class_name YiStormRows
extends RefCounted
## 칼바람 줄 쌓기의 계산 (순수·정적): 칼 시각표, 줄이 늦게 닿아 못 맞은 잔 칼의 이어 맞기 (BladeStormSkill에서 뗌, 400줄 규칙).

const SPREAD_K := 1.04  ## 번지는 바람: 줄 거리에 대한 앞날 (맞는 끝까지)
const WRAP_SAG := 0.45  ## 거의 반원인 줄의 처짐 ÷ 현 (0.5 = 온전한 반원)
const ROW_SAG := 0.3134  ## 보통 줄의 처짐 ÷ 현 (YiBowStroke의 그림: 반지름 = 현 × 0.5 ÷ 0.9)
const SAG := 0.528 - 0.1696  ## 초승달의 처짐 ÷ 현 (YiStormStrokes.crescent_rc: 반지름 = 현 × 0.528)


## 칼 n개의 시각(초, 첫 칼 0 ~ 막타 total): 잔 칼 간격은 accel.x → accel.y배로 고르게 변하고 막타 앞은 final_pause배, 전체를 total에 맞춘다.
static func cut_times(s: BladeStormSkill, n: int, total: float) -> PackedFloat32Array:
	var burst := YiStormBurst.of(s)
	if burst and n > 4:
		return YiStormBurst.times(burst, n, total)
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
	var until := YiCrescentFx.row_time(l, j + 2, r, total, s) if j + 2 < r else total - (l.top_end if j == r - 1 and top(s, l) else l.stay_end)
	return maxf(least, until - t)


## 넓게 넷째 장인가 (긴 칼바람·번지는 바람은 제 그림이 따로).
static func top(s: BladeStormSkill, l: YiCrescentData) -> bool:
	return s.radius >= l.top_from and s.side_cuts <= 0 and not s.is_line()


## 넷째 장: 앞날은 그 자리에 두고 양 끝만 길게 (먼 줄일수록, 화면 폭 wide의 0.92까지·맞는 부채 끝까지). 셋째 장과 한눈에 다르게.
static func longer(s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, a: Vector2, b: Vector2, u: float, wide: float) -> Array:
	var chord := a.distance_to(b)
	var mid := (a + b) * 0.5
	var front := (mid - center).dot(dir) + SAG * chord
	var slope := tan(deg_to_rad(s.cone_deg) * 0.5 + 0.15)  # in_cone의 여유까지
	var most := minf(2.0 * slope * front / (1.0 + 2.0 * slope * SAG), minf(wide * 0.92, l.row_most))
	var to := lerpf(chord, maxf(most, chord), u)
	var half := (b - a) / maxf(chord, 1.0) * to * 0.5
	mid -= dir * SAG * (to - chord)
	return [mid - half, mid + half]


## 번지는 바람의 줄 (38, 앞쪽 반원): [시작, 끝, 처짐 ÷ 현]. 앞의 wrap_half 줄들은 양 끝이 순신과 같은 높이에 오는 거의 온전한 반원으로 안에서 밖으로 퍼지고,
## 그 뒤 줄은 폭의 한계(row_most·화면 폭)를 지킨 채 앞날이 end까지 나가며 조금씩 펴진다. 맞는 줄과 그리는 줄이 같이 쓴다.
static func spread(l: YiCrescentData, center: Vector2, dir: Vector2, j: int, r: int, end: float, wide := INF) -> Array:
	var n := mini(l.wrap_half.size(), maxi(r - 2, 1))
	var half := minf(l.wrap_half[mini(j, n - 1)], wide * 0.49)
	var sag := WRAP_SAG
	var front := half * 2.0 * sag
	if j >= n:
		var u := float(j - n + 1) / maxf(r - n, 1)
		front = lerpf(front, maxf(end, front), u)
		sag = lerpf(WRAP_SAG, ROW_SAG, u)
		half = minf(front / (2.0 * sag), minf(l.row_most * 0.5, wide * 0.46))
	var mid := dir * (front - sag * 2.0 * half)
	var side := (dir.orthogonal() * half).rotated(deg_to_rad(l.row_tilt) * (0.4 if j % 2 == 0 else -0.4))
	return [center + mid + side, center + mid - side, sag]


## 그리는 줄 [시작, 끝]: 맞는 줄(YiCrescentFx._row)과 같되, 앞날이 화면 끝(seen)을 넘으면 모든 줄을 그 안에 고르게 (맞는 거리는 그대로).
static func on_screen(s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, j: int, r: int, seen: float, wide := INF) -> Array:
	var u := float(j) / maxf(r - 1, 1)
	if s.side_cuts > 0:
		var end := YiCrescentFx.row_d(s, l, dir, r - 1, r) * SPREAD_K
		var least: float = l.wrap_half[-1] * 2.0 * WRAP_SAG + l.wrap_step * maxi(r - l.wrap_half.size(), 0)  # 옆으로 쏴 화면이 짧아도 앞의 반원들은 그대로, 뒤 줄은 화면 끝에서 펴진다
		return spread(l, center, dir, j, r, minf(end, maxf(seen - l.seen_pad, least)), wide)
	var half := deg_to_rad(s.cone_deg) * 0.5
	var g := YiCrescentFx._row(s, l, center, dir, j, r)
	var front := cos(half) + 2.0 * sin(half) * SAG  # 줄 거리 1에 앞날이 나가는 거리 (crescent_rc의 처짐)
	var far := maxf((seen - l.seen_pad) / front, l.seen_min)
	if s.radius * l.row_far_k <= far:
		return [g[0], g[1]]
	var d := YiCrescentFx.row_d(s, l, dir, j, r)
	var near := minf(YiCrescentFx.row_d(s, l, dir, 0, r), far * 0.6)
	var k := lerpf(near, far, u) / maxf(d, 1.0)
	var a := center + ((g[0] as Vector2) - center) * k
	var b := center + ((g[1] as Vector2) - center) * k
	return longer(s, l, center, dir, a, b, u, wide) if top(s, l) else [a, b]


## 긴 칼바람의 줄 j [시작, 끝, 휜 쪽, 굵기]: 칼끝에서 부챗살처럼 벌어져, 그때 맞는 거리까지 (화면 끝 안). 굵기 th까지 더한 바깥 끝이 맞는 부채(cone_deg)의 끝이다 (38).
static func long_at(s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, j: int, r: int, t: float, total: float, seen: float, th := 0.0) -> Array:
	var half := deg_to_rad(s.cone_deg) * 0.5
	var reach := 0.0  # 여기까지 그어진 가장 먼 줄
	for i in r:
		if YiCrescentFx.row_time(l, i, r, total, s) <= t + 0.001:
			reach = maxf(reach, YiCrescentFx.row_dist(s, l, i, r))
	reach = minf(reach * (cos(half) + 2.0 * sin(half) * ROW_SAG), s.radius)  # 맞는 띠의 앞날 (YiCrescentFx.touches_rows)
	var far := maxf(minf(reach, seen - l.seen_pad), l.long_from + l.long_min)
	th = minf(th, (far - l.long_from) * l.long_slim)
	var most := maxf(half - asin(minf(th * l.long_ink / (far * 0.7), 0.9)), deg_to_rad(l.long_turn))  # 획은 길이의 7할쯤이 가장 굵다
	var turn := most * l.long_fan[j % l.long_fan.size()]
	var side := dir.orthogonal() * -signf(turn) * l.long_from * 0.2
	return [center + dir * l.long_from + side, center + dir.rotated(turn) * far, 1.0 if j % 2 == 0 else -1.0, th]


## 짝패가 부른 칼바람 (물결 탄 칼바람, 39)의 물결: 0장 크기라 가늘던 것을 두껍고 진하게. 그림만.
static func called(n: YiBowStroke, l: YiCrescentData) -> void:
	n.cres_th *= l.echo_thick
	n.cres_shade.a = minf(n.cres_shade.a * l.echo_shade, 1.0)


## 그어진 몫 k인 획의 자리 u(0 = 떠난 쪽)에서 굵기의 몫. 그림의 가는 꼬리는 다 그어질 때쯤 나오므로, 그 전에는 떠난 쪽 root만큼을 가늘게 모은다.
static func root_k(u: float, k: float, root: float) -> float:
	if root <= 0.0 or k >= 1.0:
		return 1.0
	return lerpf(1.0, lerpf(0.06, 1.0, sin(minf(u / root, 1.0) * PI * 0.5)), minf((1.0 - k) * 4.0, 1.0))


## 몸 휘두름 n번의 쪽: 모자라면 처음부터 되풀이한다 (번쩍임 간격으로 센 수가 휘두름보다 적을 때 몸이 먼저 멎지 않게).
static func swing_dirs(dirs: Array[Vector2], n: int) -> Array[Vector2]:
	var out := dirs.slice(0, n)
	while out.size() < n:
		out.append(dirs[out.size() % dirs.size()])
	return out


## 줄 last까지 그어졌을 때 보이는 줄들이 덮은 띠의 둘레.
static func row_hull(s: BladeStormSkill, center: Vector2, dir: Vector2, r: int, last: int) -> PackedVector2Array:
	var l := s.look.crescent
	var first := maxi(last - l.keep_rows, 0)
	var pts := PackedVector2Array([center])  # 띠의 뒤쪽 끝 = 영웅 (한 번 훑은 자리는 막타까지 칼바람 속, 12-28 메인)
	for j in range(first, last + 1):
		var p := YiCrescentFx._row(s, l, center, dir, j, r)
		var bend: float = float(p[2]) * l.touch_k
		if l.tex_stroke and j == last:  # 그림이 닿으면 맞는다: 그려진 초승달 앞끝(현 가운데 + 처짐)까지 (검토 12-28)
			var chord: float = (p[0] as Vector2).distance_to(p[1]); var rc := YiStormStrokes.crescent_rc(0.0, chord)
			bend = maxf(bend, chord * float(p[4]) if p.size() > 4 else rc * (1.0 - cos(asin(minf(chord * 0.5 / rc, 0.9)))))
			pts.append_array(l.arc_front(p[0], p[1], dir * bend, p.size() > 4)); bend = 0.0  # 양끝은 뒤로 휜다: 그려진 호만큼만 (37)
		var push := dir * (bend if j == last else (-float(p[2]) * l.touch_back if j == first else 0.0))
		pts.append(p[0] + push)
		pts.append(p[1] + push)
	return Geometry2D.convex_hull(pts)


static func in_hull(hull: PackedVector2Array, pos: Vector2, body: float) -> bool:
	if hull.size() < 4 or Geometry2D.is_point_in_polygon(pos, hull):
		return hull.size() >= 4
	for i in hull.size() - 1:
		if Geometry2D.get_closest_point_to_segment(pos, hull[i], hull[i + 1]).distance_to(pos) <= body:
			return true
	return false
