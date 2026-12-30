class_name StarPopFx
extends Node2D
## 성좌진 쓸어버리기 '터지는 별' (32, 메인 12-26 다시): 별자리가 넓게 펼쳐진다. 흰 빛점이 적들 자리로 튀어 나가고,
## 먹 선이 점에서 점으로 이어져 새 별자리를 그린 뒤, 점마다 금빛 붓 별이 한꺼번에 터지고 그 사이를 가는 붓 획이 잇는다 (33: 32의 흰 줄은 흰 막대로 보였다). 그 선에 닿은 적이 한 번 맞는다.
## 짧게 터지고 마르는 별과 가는 선이라 몸 위에 그린다 (예고 테 아래). 그리기 셋 (먹 선, 붓 그물, 빛점).

var ctx: SkillContext
var pts := PackedVector2Array()    # 다 그은 별자리 (세계)
var nodes := PackedVector2Array()  # 튀어 나가 앉을 자리, 잇는 차례대로 (세계)
var damage := 0
var boss_k := 1.0  ## 대장과 중장의 몫 (StarForms.boss_share)
var d: StarFormData
var hits := 0
var popped := false
var _t := 0.0
var _brush: MeshInstance2D  # 터질 때의 붓 획들 (그물 하나)
var _dots: Node2D


static func spawn(p_ctx: SkillContext, p_pts: PackedVector2Array, p_damage: int, p_boss_k: float = 1.0) -> StarPopFx:
	var fx := StarPopFx.new()
	fx.ctx = p_ctx
	fx.pts = p_pts
	fx.damage = p_damage
	fx.boss_k = p_boss_k
	fx.d = StarFormData.get_default()
	fx.z_as_relative = false
	fx.z_index = 5
	p_ctx.add_to_world(fx, p_pts[-1])
	fx._brush = MeshInstance2D.new()
	fx._brush.material = SjBrushMesh.material({"kind": 1, "thick": fx.d.pop_flash_px * 0.5, "fly": 1.0, "age": 1.0, "tail": 1.0,
		"hot": StarThread.WHITE, "ink": Color(StarThread.INK, 1.0)})
	fx.add_child(fx._brush)
	fx._dots = StarThread.light(fx, fx._draw_dots)
	return fx


## 순수: 서로 gap보다 먼 자리만, 멀리 흩어진 것부터 most개까지.
static func spread(all: PackedVector2Array, gap: float, most: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	if all.is_empty():
		return out
	var mid := Vector2.ZERO
	for p in all:
		mid += p / all.size()
	while out.size() < most:
		var best := -1
		var far := gap
		for i in all.size():
			var near := mid.distance_to(all[i]) + gap if out.is_empty() else INF
			for q in out:
				near = minf(near, q.distance_to(all[i]))
			if near >= far:
				far = near
				best = i
		if best < 0:
			break
		out.append(all[best])
	return out


## 순수: 가장 왼쪽부터 가까운 것끼리 잇는 차례 (선이 엉키지 않게).
static func chain(all: PackedVector2Array) -> PackedVector2Array:
	var left := Array(all)
	left.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var out := PackedVector2Array()
	while not left.is_empty():
		var best := 0
		for i in left.size():
			if not out.is_empty() and out[-1].distance_squared_to(left[i]) < out[-1].distance_squared_to(left[best]):
				best = i
		out.append(left.pop_at(best))
	return out


func pop_at() -> float:
	return d.wait + d.pop_swell


## 빛점이 앉아도 되는 자리: 선의 맞는 폭까지 넣어 마지막 별에서 PICK 안 (메인 12-26).
func within(p: Vector2) -> bool:
	return p.distance_to(pts[-1]) <= StrongestFoe.PICK - d.pop_line


func _open() -> void:
	var feet := PackedVector2Array()
	for p in pts:
		for en in StrongestFoe.fair(ctx.enemies_in_radius(p, d.pop_radius), pts[-1]):
			if en.health.is_alive() and within(en.global_position) and not feet.has(en.global_position):
				feet.append(en.global_position)
	nodes = spread(feet, d.pop_apart, d.pop_dots)
	for p in spread(pts, d.pop_apart, d.pop_dots):  # 적이 적으면 별자리의 별로 채운다
		if within(p) and nodes.size() < d.pop_least and spread(PackedVector2Array([p]) + nodes, d.pop_apart, 99).size() > nodes.size():
			nodes.append(p)
	nodes = chain(nodes)


func _physics_process(delta: float) -> void:
	_t += delta
	if ctx.player == null or not is_instance_valid(ctx.player) or ctx.player.is_dead():
		queue_free()
		return
	if nodes.is_empty() and _t >= d.wait:
		_open()
	if not popped and _t >= pop_at():
		popped = true
		_brush.mesh = strokes()
		_pop()
	_flash()
	queue_redraw()
	_dots.queue_redraw()
	if _t >= pop_at() + d.pop_glow:
		queue_free()


func _pop() -> void:
	var done := {}
	for i in nodes.size():
		var a := nodes[maxi(i - 1, 0)]
		for en in StrongestFoe.within(ctx.enemies_near_segment(a, nodes[i], d.pop_line), pts[-1]):
			if done.has(en.get_instance_id()) or not en.health.is_alive():
				continue
			done[en.get_instance_id()] = true
			var big := CritterSwat.is_boss_tier(en)
			if JeongForms.strike(ctx, en, roundi(damage * (d.pop_boss * boss_k if big else 1.0)), false):
				hits += 1
				if not big and en.health.is_alive() and en.launch and not en.launch.active():
					var way := en.global_position - Geometry2D.get_closest_point_to_segment(en.global_position, a, nodes[i])
					ComboSteps.launch(en, way.normalized() if way.length_squared() > 1.0 else ((nodes[i] - a).orthogonal().normalized() if i > 0 else Vector2.UP), d.pop_push)
	ctx.shake(d.pop_shake)
	if Feedback.instance:
		Feedback.instance.play(&"gugak_big", 0.0)


## 빛점 i의 지금 자리 (노드 기준): 가장 가까운 별에서 튀어 나간다. 몸 가운데 높이.
func spot(i: int) -> Vector2:
	var from := pts[0]
	for p in pts:
		if p.distance_squared_to(nodes[i]) < from.distance_squared_to(nodes[i]):
			from = p
	var k := clampf((_t - d.wait) / maxf(d.pop_swell - d.pop_link, 0.01), 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	return from.lerp(nodes[i], k) - global_position + Vector2(0, -d.pop_lift - 60.0 * sin(PI * k))


## 선들: 이어지는 동안은 차례로 뻗고, 번쩍한 뒤에는 가운데가 끊어져 양쪽 점으로 말려 든다.
func _threads(px: float, c: Color, out := StarThread.new()) -> StarThread:
	var n := nodes.size() - 1
	var drawn := clampf((_t - (pop_at() - d.pop_link)) / d.pop_link, 0.0, 1.0) * n
	var snap := clampf((_t - pop_at() - d.pop_flash) / maxf(d.pop_glow - d.pop_flash, 0.01), 0.0, 1.0)
	for i in n:
		var k := clampf(drawn - i, 0.0, 1.0)
		if k <= 0.0:
			break
		var a := spot(i)
		var b := spot(i + 1)
		if snap <= 0.0:
			var way := PackedVector2Array()
			for q in 9:
				way.append(a.lerp(b, k * q / 8.0) + bow(a, b, i) * sin(PI * k * q / 8.0))
			out.line(way, px, c)
			continue
		var part := 0.5 * (1.0 - snap * snap)
		var curl := (b - a).orthogonal().normalized() * 26.0 * snap * (1.0 if i % 2 == 0 else -1.0)
		var side := bow(a, b, i)
		out.line(PackedVector2Array([a, a.lerp(b, part * 0.6) + side * sin(PI * part * 0.6), a.lerp(b, part) + side * sin(PI * part) + curl]), px, Color(c, c.a * (1.0 - snap)))
		out.line(PackedVector2Array([b, b.lerp(a, part * 0.6) + side * sin(PI * part * 0.6), b.lerp(a, part) + side * sin(PI * part) - curl]), px, Color(c, c.a * (1.0 - snap)))
	return out


## 선 i가 옆으로 휘는 가운데 (먹 선과 터지는 획이 같은 길: 자로 그은 줄로 안 보이게).
func bow(a: Vector2, b: Vector2, i: int) -> Vector2:
	return ((b - a).orthogonal() * d.pop_bow).limit_length(d.pop_bow_max) * (1.0 if i % 2 == 0 else -1.0)


func _draw() -> void:
	if nodes.size() > 1:
		_threads(d.pop_ink_px, StarThread.INK, _threads(d.pop_ink_px * StarThread.VEIL_K, StarThread.VEIL)).flush(self, StarThread.LINE)


## 점마다 네 빛살의 붓 별 (끝 → 가운데: 가운데가 굵다) + 선마다 가는 붓 획 하나: 점에서 점으로, 조금 휘고 점 너머로 뻗는다. 획이 하나 걸러 거꾸로 가서 굵은 머리가 한쪽에 몰리지 않는다.
func strokes() -> ArrayMesh:
	var ways: Array[PackedVector2Array] = []
	var wide := PackedFloat32Array()
	var at := range(nodes.size()).map(spot)
	for i in nodes.size():
		var tilt := VfxRng.range_f(-0.3, 0.3)
		var big := lerpf(0.75, 1.0, float(i * 5 % 7) / 6.0)  # 크고 작게 (빛점과 같은 차례)
		for r in 4:
			var out := (Vector2.from_angle(PI * 0.5 * r) * d.pop_star * big).rotated(tilt)
			var ray := PackedVector2Array()
			for q in 5:
				ray.append(at[i] + out * (1.0 - q / 4.0))
			ways.append(ray)
			wide.append(big)
	for i in nodes.size() - 1:
		var a: Vector2 = at[i]
		var b: Vector2 = at[i + 1]
		var over := (b - a) * d.pop_over
		var side := bow(a, b, i)
		if i % 2 == 1:
			var c := a
			a = b
			b = c
			over = -over
		var way := PackedVector2Array()
		for q in 9:
			var k := q / 8.0
			way.append((a - over).lerp(b + over, k) + side * sin(PI * k))
		ways.append(way)
		wide.append(d.pop_thin)
	return null if ways.is_empty() else SjBrushMesh.ribbons(ways, wide)


## 붓 그물: 한 칸에 다 터지고, 하얗게 달았다가 금빛으로 식으며 결을 따라 마른다.
func _flash() -> void:
	if not popped:
		return
	var m := _brush.material as ShaderMaterial
	var k := clampf((_t - pop_at()) / d.pop_glow, 0.0, 1.0)
	m.set_shader_parameter("thick", d.pop_flash_px * 0.5 * (1.0 + 0.5 * exp(-k * 12.0)))
	m.set_shader_parameter("heat", 0.9 * maxf(1.0 - k * 5.0, 0.0))
	m.set_shader_parameter("gone", clampf((k - 0.3) / 0.7, 0.0, 1.0))


func _draw_dots(c: Node2D) -> void:
	if nodes.is_empty():
		return
	var out := StarThread.new()
	var after := clampf((_t - pop_at()) / d.pop_glow, 0.0, 1.0)
	for i in nodes.size():
		out.dot(spot(i), lerpf(d.pop_dot.x, d.pop_dot.y, float(i * 5 % 7) / 6.0) * (1.0 + (1.6 * exp(-after * 9.0) if popped else 0.0)), 1.0 - after * after)
	out.flush(c, StarThread.glow())
