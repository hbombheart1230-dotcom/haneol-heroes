class_name AllyLook
extends RefCounted
## 아군 지원 모습 시험 (12-16 안 가·나·다·라, AllyLookData — 통합 아님): AllyShow·AllyShipPainter·AllyHero가 부르는 그리기 도구.
## 판정·피해·박자와 무관 — 그리는 것만. 끈 사건(look == null 또는 on = false)은 아무것도 부르지 않는다.
## 그림은 붓 그림만: 몸·자취는 아틀라스 칸(묶임 그대로), 입자는 있는 붓 그림(brush_dot·brush_splat), 충격은 붓 고리(ink_ring).

const SHADER := preload("res://shaders/ally_reveal.gdshader")

## look이 켜져 있나.
static func on(look: AllyLookData) -> bool:
	return look != null and look.on


## 몸 칸 붓 칠함 재질 (켜져 있으면 node에 씌운다). atlas 안 칸(region)만 칠함·마름이 먹는다.
static func attach(node: CanvasItem, look: AllyLookData, atlas: Texture2D, region: Rect2) -> void:
	if not on(look) or node == null or atlas == null:
		return
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var sz := Vector2(atlas.get_size())
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("body_uv", Vector4(region.position.x / sz.x, region.position.y / sz.y, region.size.x / sz.x, region.size.y / sz.y))
	m.set_shader_parameter("axis", look.reveal_axis)
	m.set_shader_parameter("soft", look.soft)
	m.set_shader_parameter("jitter", look.jitter)
	m.set_shader_parameter("wet_ink", look.wet_ink)
	node.material = m


## 칠함(0 → 1)·마름(0 → 1)을 재질에 넘긴다.
static func set_reveal(node: CanvasItem, reveal: float, erode: float) -> void:
	var m := node.material as ShaderMaterial if node else null
	if m == null or m.shader != SHADER:
		return
	m.set_shader_parameter("reveal", clampf(reveal, 0.0, 1.0))
	m.set_shader_parameter("erode", clampf(erode, 0.0, 1.0))


## 칠함 진행: 나타나기 시작(age 0)부터 reveal_time에 걸쳐 (빨리 그어지고 끝에서 느려짐).
static func reveal_of(age: float, look: AllyLookData) -> float:
	var k := clampf((age - look.reveal_delay) / maxf(look.reveal_time, 0.001), 0.0, 1.0)
	return 1.0 - pow(1.0 - k, 2.0)


## 마름 진행: 사라짐 끝(left = 0)에서 거슬러 dry_time 동안 0 → 1.
static func dry_of(left: float, look: AllyLookData) -> float:
	return clampf(1.0 - left / maxf(look.dry_time, 0.001), 0.0, 1.0)


## 길을 따라가는 붓 띠: pts[0] = 머리(지금), 끝 = 꼬리(지나간 곳). 굵기·색은 머리 → 꼬리로 보간, alphas는 마디마다 곱.
## 아틀라스 붓 칸(region)을 띠 길이 방향으로 늘려 그린다 (한 텍스처라 묶인다). 길이가 거의 0이면 안 그린다.
static func ribbon(cv: CanvasItem, tex: Texture2D, region: Rect2, pts: PackedVector2Array, width: Vector2, head: Color,
		tail: Color, alphas: PackedFloat32Array = PackedFloat32Array()) -> int:
	var n := pts.size()
	if n < 2 or tex == null or pts[0].distance_squared_to(pts[n - 1]) < 4.0:
		return 0
	var sz := Vector2(tex.get_size())
	var uv0 := region.position / sz
	var uv1 := region.end / sz
	var drawn := 0
	for i in n - 1:
		var a := pts[i]
		var b := pts[i + 1]
		if a.distance_squared_to(b) < 0.01:
			continue
		var na := _normal(pts, i)
		var nb := _normal(pts, i + 1)
		var ta := float(i) / float(n - 1)
		var tb := float(i + 1) / float(n - 1)
		var wa := lerpf(width.x, width.y, ta) * 0.5
		var wb := lerpf(width.x, width.y, tb) * 0.5
		var ca := head.lerp(tail, ta)
		var cb := head.lerp(tail, tb)
		if alphas.size() == n:
			ca.a *= alphas[i]
			cb.a *= alphas[i + 1]
		if ca.a <= 0.003 and cb.a <= 0.003:
			continue
		var ua := lerpf(uv1.x, uv0.x, ta)  # 붓 칸의 굵은 끝(오른쪽)이 머리
		var ub := lerpf(uv1.x, uv0.x, tb)
		cv.draw_primitive(PackedVector2Array([a + na * wa, b + nb * wb, b - nb * wb, a - na * wa]),
			PackedColorArray([ca, cb, cb, ca]),
			PackedVector2Array([Vector2(ua, uv0.y), Vector2(ub, uv0.y), Vector2(ub, uv1.y), Vector2(ua, uv1.y)]), tex)
		drawn += 1
	return drawn


static func _normal(pts: PackedVector2Array, i: int) -> Vector2:
	var a := pts[maxi(i - 1, 0)]
	var b := pts[mini(i + 1, pts.size() - 1)]
	var d := b - a
	return d.normalized().orthogonal() if d.length_squared() > 0.0001 else Vector2.UP


## 아틀라스 칸 하나를 사각형 도형으로 (AllyShow._stamp과 같은 자리·돌림·뒤집기). 변환을 바꾸지 않고 꼭짓점을 직접 돌려
## 그리므로 띠·휜 몸·자취와 같은 종류의 그리기라 한 묶음으로 이어진다 (사각형·도형이 섞이면 묶음이 끊긴다, 12-16 잼).
static func quad(cv: CanvasItem, tex: Texture2D, region: Rect2, at: Vector2, ang: float, size: Vector2, col: Color, flip: bool) -> void:
	var xf := Transform2D(ang, Vector2(-1.0 if flip else 1.0, 1.0), 0.0, at)
	var h := size * 0.5
	var sz := Vector2(tex.get_size())
	cv.draw_primitive(PackedVector2Array([xf * Vector2(-h.x, -h.y), xf * Vector2(h.x, -h.y), xf * Vector2(h.x, h.y), xf * Vector2(-h.x, h.y)]),
		PackedColorArray([col, col, col, col]),
		PackedVector2Array([region.position / sz, Vector2(region.end.x, region.position.y) / sz, region.end / sz,
			Vector2(region.position.x, region.end.y) / sz]), tex)


## 몸 칸을 그리되 아래 띠(band)를 격자로 나눠 옆으로 휘게 그린다 (노 젓기·말 다리): 띠 맨 위는 그대로라 이음매가 없다.
## sway(x01, depth01) → 옆 밀림(px, 그림 쪽 좌표). 위 몸은 사각 하나. at·ang·flip은 AllyShow._stamp와 같다. 그린 칸 수.
static func warp_stamp(cv: CanvasItem, tex: Texture2D, region: Rect2, at: Vector2, ang: float, size: Vector2, col: Color,
		flip: bool, band: Vector2, sway: Callable, cols: int = 8, rows: int = 3) -> int:
	var xf := Transform2D(ang, Vector2(-1.0 if flip else 1.0, 1.0), 0.0, at)
	var top := Rect2(region.position, Vector2(region.size.x, region.size.y * band.x))
	quad(cv, tex, top, xf * Vector2(0, -size.y * 0.5 + size.y * band.x * 0.5), ang, Vector2(size.x, size.y * band.x), col, flip)
	var sz := Vector2(tex.get_size())
	var cs := PackedColorArray([col, col, col, col])
	var n := 1
	for r in rows:
		var y0 := lerpf(band.x, band.y, float(r) / rows)
		var y1 := lerpf(band.x, band.y, float(r + 1) / rows)
		var d0 := float(r) / rows
		var d1 := float(r + 1) / rows
		for c in cols:
			var x0 := float(c) / cols
			var x1 := float(c + 1) / cols
			var q := PackedVector2Array()
			var uv := PackedVector2Array()
			for corner: Vector2 in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]:
				var depth := d0 if corner.y == y0 else d1
				var dx: float = sway.call(corner.x, depth) if depth > 0.0 else 0.0
				q.append(xf * Vector2(-size.x * 0.5 + corner.x * size.x + dx, -size.y * 0.5 + corner.y * size.y))
				uv.append((region.position + corner * region.size) / sz)
			cv.draw_primitive(q, cs, uv, tex)
			n += 1
	return n


## 붓 고리 충격 (나이 age, 수명 look.ring_life 이하만): 크게 퍼지며 바로 바랜다.
static func ring(cv: CanvasItem, look: AllyLookData, at: Vector2, age: float, scale: float = 1.0) -> int:
	if look.ring_tex == null or look.ring_life <= 0.0 or age < 0.0 or age > look.ring_life:
		return 0
	var t := age / look.ring_life
	var s := lerpf(look.ring_size.x, look.ring_size.y, 1.0 - pow(1.0 - t, 2.0)) * scale
	cv.draw_texture_rect(look.ring_tex, Rect2(at - Vector2(s, s * 0.6) * 0.5, Vector2(s, s * 0.6)), false,
		Color(look.ring_color, look.ring_color.a * (1.0 - t)))
	return 1


static var _mats := {}


## 입자 한 번 뿜기 (GPUParticles2D, 한 번만 뿜고 다 지면 사라진다): parent 좌표의 at에서 dir 쪽으로 look.part_spread도 퍼짐.
static func burst(parent: Node, look: AllyLookData, at: Vector2, dir: Vector2, amount_scale: float = 1.0) -> GPUParticles2D:
	if not on(look) or look.part_tex == null or parent == null or not parent.is_inside_tree():
		return null
	var p := emitter(look, maxi(int(look.part_amount * amount_scale), 1))
	p.one_shot = true
	p.explosiveness = 0.85
	p.position = at
	p.rotation = dir.angle()
	p.finished.connect(p.queue_free)
	parent.add_child(p)
	p.emitting = true
	return p


## 입자 노드 (뿜지는 않은 채): 이어 뿜는 먼지(말 발굽)는 emitting을 켜고 자리를 따라 옮긴다 (local_coords 끔 — 뿜은 자리에 남는다).
static func emitter(look: AllyLookData, amount: int) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.name = "AllyLookParticles"
	p.amount = amount
	p.lifetime = look.part_life
	p.texture = look.part_tex
	p.local_coords = false
	p.process_material = _material(look)
	p.emitting = false
	return p


static func _material(look: AllyLookData) -> ParticleProcessMaterial:
	var key := look.get_instance_id()
	if _mats.has(key):
		return _mats[key]
	var m := ParticleProcessMaterial.new()
	m.particle_flag_disable_z = true
	m.direction = Vector3(1, 0, 0)
	m.spread = look.part_spread
	m.initial_velocity_min = look.part_speed.x
	m.initial_velocity_max = look.part_speed.y
	m.gravity = Vector3(0, look.part_gravity, 0)
	m.damping_min = 2.0
	m.damping_max = 4.0
	var w := float(look.part_tex.get_width())
	m.scale_min = look.part_size.x / w
	m.scale_max = look.part_size.y / w
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.5))
	sc.add_point(Vector2(1, 1.4))
	var sct := CurveTexture.new()
	sct.curve = sc
	m.scale_curve = sct
	m.angle_min = 0.0
	m.angle_max = 360.0
	var g := Gradient.new()
	g.set_color(0, look.part_color)
	g.set_color(1, Color(look.part_color, 0.0))
	g.add_point(0.2, look.part_color)
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	_mats[key] = m
	return m
