class_name YiCrescentFx
extends RefCounted
## 순신 칼바람의 초승달 검기 (12-25): 칼 한 번 = 휜 칼날 한 획. 한 끝에서 다른 끝으로 확 그어져 판정 순간에 다 그어지고, 꼬리부터 마른다.
## 불룩한 쪽 = 겨눈 쪽. 긋는 것은 벤 자국 부품(BladeCutFx) 그대로, 여기는 자리·기울기·길이만 정한다. 그림만 (판정·시각은 BladeStormSkill).

static var _fit: Dictionary = {}


## 잔 칼 k번째 (hit_in초 뒤 판정, gap = 다음 칼까지 초). 반환: 그 획의 자리 (시험).
static func cut(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, k: int, hit_in: float, gap: float, side := false, n := 0, last_in := 0.0) -> Array:
	var l := s.look.crescent
	if n > 2 and not side:  # 12-28: 긴 칼바람(is_line)도 같은 줄 쌓기 (폭만 좁은 부채대로)
		if k == 0:
			_rows_draw(ctx, s, l, center, dir, n, last_in)  # 가로 줄은 칼 번호가 아니라 정한 박자로 (총 시간의 몫)
		return []
	var p := place(s, center, dir, k, side, n)
	var pair := s.side_cuts > 0
	var dry := clampf(gap * l.dry_gaps * (l.pair_gap_k if pair else 1.0), l.pair_dry if pair else l.dry.x, l.dry.y)
	var cd := dried(l.cut, dry)
	_at(ctx, l.cut.draw, hit_in, func(parent: Node, age: float) -> void:
		_aged(_brush_cut(ctx, parent, l, cd, p, age), age))
	return p


## 가로 줄 모두: j째 줄은 총 시간 × (row_t.x ~ row_t.y 고르게) 에 닿고, 큰 파도(막타)는 total. 앞 줄은 남았다가 막타 뒤 가까운 줄부터 마른다.
static func _rows_draw(ctx: SkillContext, s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, n: int, total: float) -> void:
	var r := rows(s, n)
	for j in r:
		var p := _row(s, l, center, dir, j, r)
		var t := row_time(l, j, r, total, s)
		var keep := row_time(l, j + l.keep_rows, r, total, s) - t if j + l.keep_rows < r else total - t + l.stack_hold + j * l.stack_step  # 또렷한 줄은 마지막 셋까지, 그 앞은 0.2초 안에 걷힘
		if l.tex_stroke:
			_tex_row(ctx, s, l, center, dir, j, r, t, keep)
			continue
		var cd := held(l.cut, keep, l.stack_dry if j + l.keep_rows >= r else l.fold_s).duplicate() as BladeCutData
		cd.bristle += 0.18 * (j % 3)  # 줄마다 붓결을 조금 달리 (같은 그림이 되풀이돼 보이지 않게)
		cd.bristle_n *= 1.0 - 0.07 * (j % 2)
		_at(ctx, l.cut.draw, t, func(parent: Node, age: float) -> void:
			var node := BladeCutFx.play(parent, cd, p[0], p[1], p[2], p[3])
			_aged(node, age)
			lift_then_drop(node, l, j < l.behind_rows))  # 걷힘 = 획 자신이 꼬리부터 마르는 것 (held의 hold·dry). 통째 투명도로 옅어지지 않는다 (33)
	_redraw_between(ctx, s, l, center, dir, n, total, r)


## 줄이 다 놓인 뒤 막타까지: 순신이 칼을 휘두를 때마다 보이는 세 줄 가운데 하나를 같은 자리에서 다시 긋는다 (왼→오, 오→왼 번갈아, 새 그림 없이, 12-28 메인).
static func _redraw_between(ctx: SkillContext, s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, n: int, total: float, r: int) -> void:
	if l.tex_stroke:  # 새 붓획은 칼마다 다시 긋지 않는다 (33)
		return
	var ct := s.cut_times(n, total)
	var done := row_time(l, r - 1, r, total, s) + 0.02
	var shown := 0
	for k in range(1, n - 1):
		if ct[k] <= done:
			continue
		var j := maxi(r - l.keep_rows, 0) + shown % l.keep_rows
		var p := _row(s, l, center, dir, j, r)
		var flip := shown % 2 == 1
		var cd := held(l.cut, l.redraw_hold, l.fold_s).duplicate() as BladeCutData
		cd.draw = l.redraw_draw
		shown += 1
		_at(ctx, cd.draw, ct[k], func(parent: Node, age: float) -> void:
			var node := BladeCutFx.play(parent, cd, p[1] if flip else p[0], p[0] if flip else p[1], p[2], p[3])
			_aged(node, age)
			lift_then_drop(node, l, true))  # 새로 긋는 줄도 몸 위로 올리지 않는다 (33)


## 막 그어질 때만 적 위로 (lift_s초), 그 뒤엔 적 밑으로 내린다.
static func lift_then_drop(node: Node2D, l: YiCrescentData, behind := false) -> void:
	if node == null or not node.is_inside_tree() or l.lift_s <= 0.0:  # lift_s 0 = 올리지 않는다 (순신 위를 덮지 않게, 33)
		return
	var z := node.z_index
	var rel := node.z_as_relative
	node.z_as_relative = false
	node.z_index = l.head_z
	node.get_tree().create_timer(l.lift_s, false).timeout.connect(func() -> void:
		if is_instance_valid(node):
			node.z_index = l.row_z if behind else z
			node.z_as_relative = rel and not behind)


static func row_time(l: YiCrescentData, j: int, r: int, total: float, s: BladeStormSkill = null) -> float:
	if s != null and s.is_line():  # 긴 칼바람: 치는 시간 전체를 묶음 수로 똑같이 나눠 한 줄씩 (12-28 메인, 어느 0.1초에도 물결 하나)
		var w := wave_of(s, j, r)
		var waves := 2 if r < 8 else 3
		var wi := mini(j * waves / maxi(r, 1), waves - 1)
		return total * lerpf(l.line_t.x, l.line_t.y, (float(wi) + float(w.x) / maxf(w.y, 1)) / waves)
	return total * lerpf(l.row_t.x, l.row_t.y, float(j) / maxf(r - 1, 1))


## 첫 줄 거리: 긴 칼바람(줄 모드)만 영웅 가까이서 시작.
static func near_of(s: BladeStormSkill, l: YiCrescentData) -> float:
	return l.line_near if s != null and s.is_line() else l.row_near


## 획의 자리 (순수): [긋기 시작, 끝, 휜 폭 px, 불룩한 쪽]. 칼 번호의 수열로 엇갈린다.
static func _len_r(s: BladeStormSkill) -> float:
	var l := s.look.crescent
	return minf(s.radius, l.len_radius) if l.len_radius > 0.0 else s.radius


const LINE_FILL := 0.8  ## 외줄기 앞 칼질 획의 현 = 그 자리 맞는 폭 × 이 값


static func place(s: BladeStormSkill, center: Vector2, dir: Vector2, k: int, side := false, n := 0) -> Array:
	var l := s.look.crescent
	var narrow := side or s.is_line()  # 옆 칼·외줄기: 겨눈 줄 위에 짧은 획이 차례로
	if not narrow:
		return _forward(s, l, center, dir, k)
	var a := dir
	var out := a.rotated(deg_to_rad(l.lean_deg) * 0.4 * (1.0 if k % 2 == 0 else -1.0) * lerpf(0.4, 1.0, _seq(k, 0.754878)))
	var length := _len_r(s) * (l.side_len_k if side else l.line_len_k)
	if not side and s.is_line():  # 외줄기의 앞 칼질도 그 자리에서 실제로 맞는 부채 폭의 LINE_FILL배까지 (짧은 획 조각으로만 보이던 것, 메인 12-27)
		var tip_d := s.radius * l.reach_k[k % l.reach_k.size()]
		length = maxf(length, LINE_FILL * 2.0 * tip_d * tan(deg_to_rad(s.cone_deg) * 0.5))
	var bend := length * lerpf(l.bend_k.x, l.bend_k.y, _seq(k, 0.381966)) * GrowthStep.k(l.thick_by_stage, s.vfx_level)
	var tip := center + a * s.radius * (1.0 if side else l.reach_k[k % l.reach_k.size()])
	var mid := tip - out * bend * 0.5  # 부품의 띠 가운데 줄: 날은 거기서 반 폭 앞
	mid -= a * _over(l, center, mid - out.orthogonal() * length * 0.5, mid + out.orthogonal() * length * 0.5, out, bend, s.radius)
	var along := out.orthogonal() * length * 0.5 * (1.0 if k % 2 == 0 else -1.0)  # 오가는 칼
	return [mid - along, mid + along, bend, out]


## 가로 베기 줄 (12-27 사용자 "가로로 그으면서 앞쪽으로 쌓아 나가"): 줄은 5 + 많이 한 장마다 1줄, 맨 끝은 막타의 큰 파도.
## 잔 칼 n-1번 가운데 줄이 시작되는 칼에서만 그린다 (남는 칼은 영웅 둘레 몸 그림자가 맡음). 줄 j는 영웅 앞 row_near ~ 반경을 (R+1)칸으로 나눈 자리.
static func rows(s: BladeStormSkill, n: int) -> int:
	var wide := SkillRows.wide_of(s.vfx_level) if SkillRows.packed(s.vfx_level) else 0  # 넓게 한 장마다 앞에 줄 하나 더 (33)
	return clampi(5 + wide + maxi(s.extra_cuts, 0), 2, maxi(n - 2, 2))


## 줄 j의 영웅으로부터 거리 (px).
static func row_dist(s: BladeStormSkill, l: YiCrescentData, j: int, r: int) -> float:
	var w := wave_of(s, j, r)  # 긴 칼바람: 줄 묶음이 앞으로 다 나가면 다시 영웅 앞에서 (12-28 메인), 완성은 한 묶음
	return lerpf(near_of(s, l), s.radius * l.row_far_k, float(w.x) / maxf(w.y - 1, 1))


## 줄 j의 영웅으로부터 거리 + 위로 쏠 때 첫 줄을 더 앞으로 (몸 끝 90px 비움).
static func row_d(s: BladeStormSkill, l: YiCrescentData, dir: Vector2, j: int, r: int) -> float:
	return row_dist(s, l, j, r) + l.up_extra * maxf(-dir.y, 0.0) * (1.0 - float(j) / maxf(r - 1, 1))


## 33 붓획 재료로 줄 하나: 같은 거리의 원호 (양 끝 부채 끝, 불룩한 쪽 앞)에 29의 흰 물결 결 띠, 번갈아 왼→오·오→왼.
static func _tex_row(ctx: SkillContext, s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, j: int, r: int, t: float, keep: float) -> void:
	var sw := YiFinisherFrame.get_default().swing_hit.duplicate() as SwingStripData
	sw.draw = l.row_draw
	sw.peak_at = 1.0
	sw.hold = maxf(keep, 0.05)
	sw.dry = 0.2
	var sgn := 1.0 if j % 2 == 0 else -1.0
	var d := row_d(s, l, dir, j, r)
	var bend := lerpf(l.row_bend.x, l.row_bend.y, float(j) / maxf(r - 1, 1)) * GrowthStep.k(l.thick_by_stage, s.vfx_level)
	var at := center + dir.orthogonal() * l.row_shift * sgn
	var half := deg_to_rad(s.cone_deg) * 0.5
	var tilt := deg_to_rad(l.row_tilt) * sgn
	_at(ctx, sw.peak_t(), t, func(_parent: Node, age: float) -> void:
		var n := YiBowStroke.spawn(ctx, s.look.streak_tex, sw, at, dir, sgn, d, 1.0, bend, tilt)
		if n:
			n.arc_half = half
			n.arc_r = d - bend * 0.35
			n._t = age)


## 33 막타: 순신 앞에서 확 그어져(row_draw 쯤) 짧은 숨 뒤 길이 끝(= 앞날)까지 날아가며 부채 폭이 같은 각으로 넓어지고, 꼬리부터 마른다.
static func _tex_last(ctx: SkillContext, s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, hit_in: float, size: float, side: float) -> void:
	var f := YiFinisherFrame.get_default()
	var sw := f.swing_final.duplicate() as SwingStripData
	sw.draw = 0.12
	sw.peak_at = 1.0
	sw.hold = l.fly_gap + l.fly_time + 0.06
	sw.dry = 0.28
	var big := side > 0.0
	var width := l.last_px * GrowthStep.k(l.thick_by_stage, s.vfx_level) * (1.0 if big else 0.6)
	var reach := s.radius * size
	var lead := sw.draw + l.fly_gap + l.fly_time  # 그어지기 시작부터 앞날이 닿을 때까지
	_at(ctx, lead, hit_in, func(_parent: Node, age: float) -> void:
		var n := YiBowStroke.spawn(ctx, s.look.final_stroke_tex, sw, center, dir, side, reach, 1.0, width)
		if n:
			n.arc_half = deg_to_rad(last_deg(s)) * 0.5
			n.arc_r = reach - width * 0.35
			n.fly_r0 = n.arc_r * l.fly_start_k
			n.fly_t0 = sw.draw + l.fly_gap
			n.fly_t = l.fly_time
			n._t = age)


## 줄 j가 몇째 묶음에서 몇째인가 [묶음 안 번호, 그 묶음 줄 수]. 완성은 한 묶음, 긴 칼바람(줄 모드)은 줄 8 미만 둘·그 이상 셋 (벤 수·총 피해는 그대로, 나눠 그리기만).
static func wave_of(s: BladeStormSkill, j: int, r: int) -> Vector2i:
	var waves := 1
	if s.is_line():
		waves = 2 if r < 8 else 3
	var w := mini(j * waves / maxi(r, 1), waves - 1)
	var first := int(ceil(float(w * r) / waves))
	var nxt := int(ceil(float((w + 1) * r) / waves)) if w < waves - 1 else r
	return Vector2i(j - first, maxi(nxt - first, 1))


## 시각 t의 잔 칼 판정이 닿는 거리: 그 시각까지 그어진 가장 먼 줄까지 (쌓인 데 전부). 첫 줄 전엔 첫 줄까지.
static func row_reach(s: BladeStormSkill, t: float, n: int, total: float) -> float:
	if s.look == null or s.look.crescent == null or n < 3:
		return INF
	var l := s.look.crescent
	var r := rows(s, n)
	var last := 0
	for j in r:
		if row_time(l, j, r, total, s) <= t + 0.001:
			last = j
	var far := 0.0  # 아직 보이는 줄(마지막 keep_rows+1개) 가운데 가장 먼 줄까지 (묶음이 다시 시작해도 앞 묶음 줄이 보이는 동안은 닿는다)
	for j in range(maxi(last - l.keep_rows, 0), last + 1):
		far = maxf(far, row_dist(s, l, j, r))
	return far + l.row_margin


## 거리 d의 적이 잔 칼 n-1번 중 몇 번 맞나 (그려진 줄이 닿는 동안).
static func hits_at(s: BladeStormSkill, d: float, n: int, total: float) -> int:
	var at := s.cut_times(n, total)
	var m := 0
	for k in n - 1:
		if d <= row_reach(s, at[k], n, total):
			m += 1
	return m


## 반환: [시작, 끝, 휜 폭 px, 불룩한 쪽(앞)].
static func _row(s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, j: int, r: int) -> Array:
	var d := row_d(s, l, dir, j, r)
	var half := deg_to_rad(s.cone_deg) * 0.5
	var a := center + dir.rotated(-half) * d
	var b := center + dir.rotated(half) * d
	var mid := (a + b) * 0.5
	var shift := dir.orthogonal() * l.row_shift * (1.0 if j % 2 == 0 else -1.0)  # 줄마다 번갈아 왼·오로 치우침: 가로 평행선으로 안 보이게
	var tilt := deg_to_rad(l.row_tilt) * (1.0 if j % 2 == 0 else -1.0) * lerpf(0.8, 1.0, _seq(j, 0.618034))  # 자로 댄 동심원이 되지 않게
	a = mid + (a - mid).rotated(tilt) + shift
	b = mid + (b - mid).rotated(tilt) + shift
	if s.is_line() and a.distance_to(b) < l.line_min_w:  # 12-28: 가까운 줄은 폭 line_min_w (그림과 판정이 같이 넓어진다, 먼 쪽은 그대로)
		var m2 := (a + b) * 0.5
		var half_v := (b - a).normalized() * l.line_min_w * 0.5 if a != b else dir.orthogonal() * l.line_min_w * 0.5
		a = m2 - half_v
		b = m2 + half_v
	var bend := lerpf(l.row_bend.x, l.row_bend.y, float(j) / maxf(r - 1, 1)) * GrowthStep.k(l.thick_by_stage, s.vfx_level) * (l.line_bend_k if s.is_line() else 1.0)  # 띠 두께는 px: 닿는 끝이 길어져도 굵어지지 않고 장마다 ×1.15까지 (33)  # 긴 칼바람: 줄이 좁은 만큼 띠를 두껍게 (흰 마루 px가 완성의 줄만큼 남도록, 12-28)
	if j % 2 == 1:
		return [b, a, bend, dir]
	return [a, b, bend, dir]


## 시각 t에 보이는 줄들이 덮은 띠 안인가 (12-28 메인): 영웅 앞에서 가장 앞 보이는 줄까지(이미 훑은 자리 포함), 폭은 줄의 실제 폭(앞 줄은 앞으로 touch_k, 뒤 줄은 뒤로 touch_back만큼 불룩). 막 접힌 줄은 옅어질 때까지 남는다. 그림보다 넓게는 하지 않는다.
static func touches_rows(s: BladeStormSkill, center: Vector2, dir: Vector2, n: int, total: float, t: float, pos: Vector2, body: float) -> bool:
	if s.look == null or s.look.crescent == null or n < 3:
		return false
	var l := s.look.crescent
	var r := rows(s, n)
	var last := -1
	for j in r:
		if row_time(l, j, r, total, s) <= t + 0.001:
			last = j
	if last < 0:
		return false
	var first := maxi(last - l.keep_rows, 0)
	var pts := PackedVector2Array([center])  # 띠의 뒤쪽 끝 = 영웅 (한 번 훑은 자리는 막타까지 칼바람 속, 12-28 메인)
	for j in range(first, last + 1):
		var p := _row(s, l, center, dir, j, r)
		var push := dir * float(p[2]) * (l.touch_k if j == last else (-l.touch_back if j == first else 0.0))
		pts.append(p[0] + push)
		pts.append(p[1] + push)
	var hull := Geometry2D.convex_hull(pts)
	if hull.size() < 4:
		return false
	if Geometry2D.is_point_in_polygon(pos, hull):
		return true
	for i in hull.size() - 1:
		if Geometry2D.get_closest_point_to_segment(pos, hull[i], hull[i + 1]).distance_to(pos) <= body:
			return true
	return false


## 막지 않고 남아 있다가 마르는 자료 (hold초 뒤 dry초).
static func held(d: BladeCutData, hold: float, dry: float) -> BladeCutData:
	var key := "k%d:%d:%d" % [d.get_instance_id(), roundi(hold * 100.0), roundi(dry * 100.0)]
	if not _fit.has(key):
		var c := d.duplicate() as BladeCutData
		c.hold = roundf(hold * 100.0) / 100.0
		c.dry = dry
		_fit[key] = c
	return _fit[key]


## 부채 칼질: 영웅 앞에서 시작해 겨눈 쪽으로 길게 나가 맞는 끝(reach_k 몫)에 닿는 한 획 (12-27). 휜 쪽은 칼마다 번갈아.
## 반환: [시작, 끝, 휜 폭 px, 불룩한 쪽].
static func _forward(s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, k: int) -> Array:
	var half := deg_to_rad(s.cone_deg) * 0.5
	var turn: float = minf(deg_to_rad(l.spread_deg), half * 0.75) * [-1.0, 1.0, 0.0][k % 3] * lerpf(0.75, 1.0, _seq(k, 0.569840))
	var sgn := 1.0 if k % 2 == 0 else -1.0
	var a := dir.rotated(turn)
	var lean := deg_to_rad(l.lean_deg) * sgn * lerpf(0.4, 1.0, _seq(k, 0.754878))  # 끝이 한쪽으로 쓸려 나감
	var tip_dir := a.rotated(lean)
	var from := center + a.rotated(-lean * 0.8) * s.radius * lerpf(l.start_k.x, l.start_k.y, _seq(k, 0.618034))
	var to := center + tip_dir * s.radius * l.reach_k[k % l.reach_k.size()] * l.reach_over
	var length := from.distance_to(to)
	var bend := length * lerpf(l.bend_k.x, l.bend_k.y, _seq(k, 0.381966)) * GrowthStep.k(l.thick_by_stage, s.vfx_level)
	var out := (to - from).normalized().orthogonal() * sgn  # 불룩한 쪽 (길 옆)
	var back := _over(l, center, from, to, out, bend, s.radius * l.reach_over) * 0.2  # 획 끝이 실제 맞는 끝까지 닿게: 날의 불룩한 쪽이 조금 넘는 것은 그대로 둔다
	if back > 0.0:  # 날이 맞는 끝을 넘으면 그만큼 안으로
		var m := (to - from).normalized()
		from -= m * back
		to -= m * back
	return [from, to, bend, out]


## 띠(from → to, 날 쪽 out, 폭 bend)의 날이 반경을 넘는 만큼 (px, 없으면 0).
static func _over(l: YiCrescentData, center: Vector2, from: Vector2, to: Vector2, out: Vector2, bend: float, radius: float) -> float:
	var over := 0.0
	var bow := l.cut.bow if l.cut else 0.55
	for i in 9:
		var u := i / 4.0 - 1.0
		var p := from.lerp(to, (u + 1.0) * 0.5) + out * bend * (0.5 - bow * u * u)
		over = maxf(over, (p - center).length() - radius)
	return over


## 막타: 가장 큰 초승달 한 획이 맞는 끝을 따라 부채를 훑는다 (판정 순간 = 다 그어진 때).
static func last(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, hit_in: float) -> void:
	_sweep(ctx, s, s.look.crescent.last, center, dir, hit_in, s.look.crescent.last_over, 1.0)


static func _sweep(ctx: SkillContext, s: BladeStormSkill, d: BladeCutData, center: Vector2, dir: Vector2, hit_in: float, size: float,
		side: float) -> void:
	var l := s.look.crescent
	if l.tex_stroke:
		_tex_last(ctx, s, l, center, dir, hit_in, size, side)
		return
	if l.last_px > 0.0:  # 막타 띠 두께는 px (반지름이 커져도 굵어지지 않고 장마다 thick_by_stage, 작은 앞 획은 6할)
		d = d.duplicate() as BladeCutData
		d.depth = l.last_px * GrowthStep.k(l.thick_by_stage, s.vfx_level) * (0.6 if side < 0.0 else 1.0) / maxf(s.radius * size, 1.0)
	_at(ctx, d.draw, hit_in, func(parent: Node, age: float) -> void:
		var node := cone(ctx, parent, d, center, dir, s.radius * size, last_deg(s), side, s.look.crescent, age)
		_aged(node, age)
		lift_then_drop(node, s.look.crescent))


## 막타가 훑는 각 (도).
static func last_deg(s: BladeStormSkill) -> float:
	return minf(s.cone_deg * s.look.crescent.last_arc_k, s.look.crescent.last_max_deg)


## 완성의 막타: 작은 획이 반대쪽에서 먼저 스치고, 큰 획 하나.
static func grand_last(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, hit_in: float) -> void:
	var l := s.look.crescent
	_sweep(ctx, s, dried(l.last, l.pre_dry), center, dir, hit_in - l.pre_lead, l.pre_k * l.last_over, -1.0)
	last(ctx, s, center, dir, hit_in)


## 마르는 초만 바꾼 자료 (0.01초마다 하나만 만들어 다시 쓴다).
static func dried(d: BladeCutData, sec: float) -> BladeCutData:
	var key := "%d:%d" % [d.get_instance_id(), roundi(sec * 100.0)]
	if not _fit.has(key):
		var c := d.duplicate() as BladeCutData
		c.dry = roundf(sec * 100.0) / 100.0
		_fit[key] = c
	return _fit[key]


static func _seq(k: int, step: float) -> float:
	return fposmod(k * step + 0.3, 1.0)


## 판정 hit_in초 전, 긋는 초만큼 앞서 띄운다. 이미 늦었으면 (첫 칼) 반쯤 그어진 채로 바로.
static func _at(ctx: SkillContext, draw: float, hit_in: float, fn: Callable) -> void:
	if ctx == null or ctx.fx == null:
		return
	var fx := ctx.fx
	var wait := hit_in - draw
	if wait <= 0.0:
		fn.call(fx, minf(-wait, draw * 0.5))
	elif is_instance_valid(ctx.player):
		TickDelay.after(ctx.player, wait, func() -> void:
			if is_instance_valid(fx) and not ctx.stopped:
				fn.call(fx, 0.0))


## 순신 기술의 한 붓: 파도격이 쓰는 물결 그림 (흰 물마루 + 쪽빛 몸). 회색 매화 붓(brush_stroke)이 아니다 (12-26 잿빛).
static func wave() -> Texture2D:
	return load("res://assets/vfx/wave_band_indigo.png") as Texture2D


## 잔 칼 한 획 (p = place()): 31의 이어진 초승달 모양 (BladeCutFx), 색·붓결만 파도 붓 (BladeCutData.brush).
static func _brush_cut(_ctx: SkillContext, parent: Node, l: YiCrescentData, d: BladeCutData, p: Array, age: float) -> Node2D:
	var h := BladeCutFx.play(parent, head_data(d, l), p[0], p[1], p[2], p[3]) if l.head_span > 0.0 else null
	if h:
		h.z_as_relative = false
		h.z_index = l.head_z
		h.set_meta(&"head", true)
		_aged(h, age)
	return BladeCutFx.play(parent, d, p[0], p[1], p[2], p[3])


## 앞머리 그림 자료: 보이는 길이가 head_span뿐이고 바로 마른다 (적 몸 위에서 지금 베는 자리만).
static func head_data(d: BladeCutData, l: YiCrescentData) -> BladeCutData:
	var key := "h%d:%d" % [d.get_instance_id(), roundi(l.head_span * 100.0)]
	if not _fit.has(key):
		var c := d.duplicate() as BladeCutData
		c.span = l.head_span
		c.hold = 0.0
		c.dry = minf(c.dry, 0.04)
		_fit[key] = c
	return _fit[key]


## 막타·날아가는 초승달: 부채를 도는 한 획 (같은 모양·같은 붓, 크기만 다르다).
static func cone(_ctx: SkillContext, parent: Node, d: BladeCutData, origin: Vector2, aim: Vector2, radius: float, deg: float, side: float,
		l: YiCrescentData, age := 0.0) -> Node2D:
	if l.head_span > 0.0:
		var h := BladeCutFx.cone(parent, head_data(d, l), origin, aim, radius, deg, side)
		if h:
			h.z_as_relative = false
			h.z_index = l.head_z
			h.set_meta(&"head", true)
			_aged(h, age)
	return BladeCutFx.cone(parent, d, origin, aim, radius, deg, side)


static func _aged(fx: Node2D, age: float) -> void:
	if fx == null or age <= 0.0:
		return
	if fx is BladeCutFx:
		(fx as BladeCutFx)._t = age
		(fx as BladeCutFx)._step()
