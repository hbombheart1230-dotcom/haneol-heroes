class_name ConstellationView
extends RefCounted
## 성좌진 겨눔 화면 상자 (ConstellationSkill에서 뗌): 카메라에 보이는 곳에서 margin만큼 안쪽.
## wide > 1이면 가로만 그만큼 넓힌다 — 끌어서 거리를 고른 조준만 (사용자 12-10 '기 모으며 조준할 때 가로가 답답해').
## 부르기(끌지 않음)는 wide 1 그대로 (끈 세기 1 = 820px가 우두머리 위로 몰리던 14.1 문제, SkillContext.aim_reach_chosen).


## 화면 상자 (월드 좌표). 카메라가 없거나 margin < 0이면 빈 Rect2 (= 자르지 않음).
static func box(node: Node, margin: float, wide: float = 1.0) -> Rect2:
	var vp := node.get_viewport() if node and node.is_inside_tree() else null
	var cam := vp.get_camera_2d() if vp else null
	if margin < 0.0 or cam == null:
		return Rect2()
	var half := (CameraView.half(vp, cam) - Vector2.ONE * margin).maxf(1.0)  # 0이면 빈 상자로 읽혀 자르기를 건너뛴다 (검토)
	half.x *= maxf(wide, 1.0)
	return Rect2(CameraView.center(cam) - half, half * 2.0)


## origin에서 dir로 상자 끝까지의 거리 (상자가 없으면 끝 없음).
static func reach(node: Node, origin: Vector2, dir: Vector2, margin: float, wide: float = 1.0) -> float:
	var b := box(node, margin, wide)
	if not b.has_area() or dir.length_squared() < 0.0001:
		return INF
	var k := fit_scale(origin, PackedVector2Array([origin + dir.normalized() * 100000.0]), b.position, b.end)
	return maxf(k * 100000.0, 0.0)


## 조준 끝(월드)이 보이는 화면(margin 안쪽, 넓히지 않은 상자) 밖이면, 그 방향 화면 가장자리에 붓 화살촉 하나 (canvas 기준 자리).
## 반환: 그렸는지. 색은 조준 먹 (빨강·금 없음).
static func edge_mark(canvas: Node2D, end_world: Vector2, margin: float, d: ChargeMarkerData, c: float) -> bool:
	var b := box(canvas, maxf(margin, 0.0))
	if not b.has_area() or b.grow(0.5).has_point(end_world):  # 끝이 가장자리에 붙은 경우(오른쪽·아래 끝 미포함) 헛표시 막기
		return false
	var from := canvas.global_position
	var dir := end_world - from
	if dir.length_squared() < 0.0001:
		return false
	var k := fit_scale(from.clamp(b.position, b.end), PackedVector2Array([from.clamp(b.position, b.end) + dir]), b.position, b.end)
	var at := from.clamp(b.position, b.end) + dir * k - from
	var a := lerpf(d.aim_alpha_min, d.aim_alpha_max, c)
	var sz := Vector2.ONE * d.aim_line_width * 20.0
	InkPaint.stamp(canvas, InkPaint.SPLAT, at, dir.angle(), sz * 1.3, Color(d.aim_fill, minf(d.aim_fill.a * a * 2.5, 0.8)))
	InkPaint.stamp(canvas, InkPaint.ARROW_HEAD, at, dir.angle(), sz, Color(d.aim_ink, d.aim_ink.a * a))
	return true


## 앞 n개 중 [lo, hi] 상자 밖 별을 뺀다 (n 뒤 별은 그대로). 앞 n개가 다 빠지면 첫 별을 상자 가장자리로 당겨 하나 남긴다.
static func drop_outside(pts: PackedVector2Array, n: int, lo: Vector2, hi: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		if pts[i] == pts[i].clamp(lo, hi):
			out.append(pts[i])
	if out.is_empty() and n > 0:
		out.append(pts[0].clamp(lo, hi))
	for i in range(n, pts.size()):
		out.append(pts[i])
	return out


## origin에서 pts로 뻗은 별자리를 같은 비율 k(0~1)로 줄여 모두 [lo, hi] 상자 안에 들게 하는 가장 큰 k.
static func fit_scale(origin: Vector2, pts: PackedVector2Array, lo: Vector2, hi: Vector2) -> float:
	var k := 1.0
	for p in pts:
		var v := p - origin
		for ax in 2:
			if v[ax] > 0.001:
				k = minf(k, (hi[ax] - origin[ax]) / v[ax])
			elif v[ax] < -0.001:
				k = minf(k, (lo[ax] - origin[ax]) / v[ax])
	return clampf(k, 0.0, 1.0)


## 조준 표시 (ConstellationSkill.draw_aim에서 뗌).
static func draw_aim(sk: ConstellationSkill, canvas: CanvasItem, c: float, dir: Vector2, d: ChargeMarkerData, power: float) -> bool:
	var pts := PackedVector2Array([Vector2.ZERO])
	if sk.steers_reach():
		var at := (canvas as Node2D).global_position if canvas is Node2D else Vector2.ZERO
		pts.append_array(sk.star_points(Vector2.ZERO, dir, sk.star_count(c), minf(sk.steer_far(power), sk.view_reach(canvas, at, dir, sk.aim_view_wide)), -1.0, true, c))
	else:
		pts.append_array(sk.star_points(Vector2.ZERO, dir, sk.star_count(c), -1.0, -1.0, false, c))
	ChargeAim.draw_polyline_aim(canvas, pts, sk.line_width, c, d)
	if canvas is Node2D and sk.aim_view_wide > 1.0:  # 끝이 화면 밖이면 가장자리에 방향 표시
		edge_mark(canvas as Node2D, (canvas as Node2D).global_position + pts[pts.size() - 1], sk.aim_view_margin, d, c)
	return true


## 북두칠성: 다 그은 별자리의 별이 한꺼번에 터진다 (패 v4 — 그을 때마다 터지면 별비에 묻혀 켜도 안 달라 보였다). 맞은 수.
static func burst_stars(sk: ConstellationSkill, ctx: SkillContext, pts: PackedVector2Array) -> int:
	var hits := 0
	for p in pts:
		for en in ctx.enemies_in_radius(p, sk.star_burst_radius):
			if ctx.hit(en, roundi(sk.damage * 0.5), not sk.shower):  # 유성우면 멈춤은 큰 별·선 끝 한 번만
				hits += 1
		if sk.star_burst_vfx:  # 코드 붓 빛살·별 부스러기 (반경 + 몸에 맞춤)
			StarRayFx.burst(p, sk.star_burst_radius + sk.star_burst_edge_px)
	if sk.link_light:
		sk.link_light.on_done(pts[0], pts, sk.vfx_level)
	return hits
