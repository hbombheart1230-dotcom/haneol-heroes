class_name AcornFall
extends Node2D
## 묵포공 도토리 벼락 (12-23 사용자 "그림이 아닌 그래픽으로"): 큰 도토리 하나와 작은 것 몇이 하늘에서 떨어져, 판정이 터지는 바로 그때 닿고,
## 튀고, 옆으로 구르다 멈춘 뒤 사라진다. 도토리는 픽셀마다 비춰 그린 입체라 (acorn.gdshader) 구르는 대로 깍정이와 빛이 돈다.
## 움직임은 높이 하나와 바닥 두 방향의 물리 (고정 걸음), 구름은 간 거리 ÷ 반지름. 닿는 순간만 짧은 붓 획. 판정·예고는 BossMark 그대로.
## 그리기: 바닥 그늘·바닥 도토리 한 번 + 공중 도토리 한 번 + 획 한 번.

const DATA := preload("res://data/combat/acorn_fall.tres")
const SHADER := preload("res://shaders/acorn.gdshader")
const STEP := 1.0 / 120.0
const AIR := 34.0  ## 이보다 높으면 몸 위 층
const REST := 60.0  ## 이보다 느리게 떨어지면 더 안 튄다 (px/초)


class Nut extends RefCounted:
	var at := Vector2.ZERO  # 바닥 자리 (이 노드 기준)
	var vel := Vector2.ZERO
	var z := 0.0
	var vz := 0.0
	var size := 20.0
	var axis := Vector3(0, -1, 0)  # 꼭지 쪽 (오른쪽·아래·보는 쪽)
	var spin := Vector3.ZERO  # 도는 축 × 빠르기 (rad/초)
	var wait := 0.0  # 떨어지기까지
	var kick := Vector2.ZERO  # 처음 닿을 때 옆으로
	var touched := false
	var big := false


	## 고정 걸음 하나. 처음 닿았으면 true.
	func step(dt: float, d: AcornFallData) -> bool:
		if wait > 0.0:
			wait -= dt
			return false
		var first := false
		var air := z > 0.0 or vz > 0.0
		if air:
			vz -= d.gravity * dt
			z += vz * dt
			if z <= 0.0:
				z = 0.0
				if not touched:
					touched = true
					first = true
					vel += kick
				vz = -vz * d.bounce
				vel *= d.keep
				if vz < REST:
					vz = 0.0
				_roll_spin()
		else:
			vel *= exp(-d.roll_drag * dt)
			if vel.length() < 9.0:
				vel = Vector2.ZERO
			_roll_spin()
		at += vel * dt
		if spin.length_squared() > 0.0001:
			axis = axis.rotated(spin.normalized(), spin.length() * dt).normalized()
		return first


	## 바닥에 닿아 있으면 미끄러지지 않고 구른다: 도는 빠르기 = 간 거리 ÷ 반지름.
	func _roll_spin() -> void:
		spin = Vector3(-vel.y, vel.x, 0.0) / maxf(size * 0.62, 1.0)


	func still() -> bool:
		return touched and z <= 0.0 and vz <= 0.0 and vel == Vector2.ZERO


var d: AcornFallData = DATA
var mark: BossMark
var nuts: Array[Nut] = []
var _t := 0.0
var _left := 0.0  # 아직 안 쓴 시간 (고정 걸음)
var _dropping := false
var _hit_t := INF
var _radius := 70.0
var _ground: MultiMeshInstance2D
var _air: MultiMeshInstance2D
var _brush := BrushRibbons.new()


static func attach(m: BossMark) -> AcornFall:
	var host := m.get_parent()
	if host == null or GameTime.clock.is_valid():
		return null
	var f := AcornFall.new()
	f.mark = m
	f.d = m.data.fall
	f._radius = m.data.radius
	host.add_child(f)
	host.move_child(f, 0)
	f.global_position = m.global_position
	return f


func _ready() -> void:
	var n := d.small_count + 1
	_ground = _layer(n * 2)  # 그늘 + 바닥 도토리
	_air = _layer(n)
	_air.z_as_relative = false
	_air.z_index = 18  # 몸 위, 맞음 섬광(20) 아래


func _layer(n: int) -> MultiMeshInstance2D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = ChainLinks._quad()
	mm.instance_count = n
	mm.visible_instance_count = 0
	var node := MultiMeshInstance2D.new()
	node.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	node.material = mat
	add_child(node)
	return node


## 떨어뜨리기 시작: left초 뒤 큰 것이 가운데에 닿게.
func drop(left: float) -> void:
	_dropping = true
	for i in d.small_count + 1:
		var u := Nut.new()
		u.big = i == 0
		u.size = d.big if u.big else VfxRng.range_f(d.small.x, d.small.y)
		var way := Vector2.from_angle(VfxRng.f() * TAU)
		if not u.big:
			u.at = way * _radius * VfxRng.range_f(0.35, 0.9)
			u.wait = maxf(VfxRng.range_f(d.small_late.x, d.small_late.y), 0.0)
		var fall := maxf(left, 0.05)
		u.z = d.height
		u.vz = -(d.height - 0.5 * d.gravity * fall * fall) / fall
		var k := d.kick if u.big else d.small_kick
		u.kick = way * VfxRng.range_f(k.x, k.y)
		u.axis = Vector3(VfxRng.range_f(-0.5, 0.5), -1.0, VfxRng.range_f(-0.4, 0.6)).normalized()
		u.spin = Vector3(VfxRng.range_f(-7.0, 7.0), VfxRng.range_f(-7.0, 7.0), VfxRng.range_f(-9.0, 9.0)) * (0.5 if u.big else 1.0)
		nuts.append(u)


## 판정이 터졌다 (BossMark._strike): 큰 것이 바로 지금 닿는다.
func land() -> void:
	if not _dropping:
		drop(0.02)
	var b := nuts[0]
	b.z = 0.0
	b.vz = minf(b.vz, -900.0)
	_hit_t = 0.0
	mark = null
	var fb := Feedback.instance
	if fb:
		fb.play(&"mat_blunt", 0.05, 0.75)
		fb.add_trauma(d.shake)


func _process(delta: float) -> void:
	_t += delta
	if mark != null and (not is_instance_valid(mark) or mark.is_queued_for_deletion()):
		queue_free()  # 예고가 끊김
		return
	if mark != null and mark._must_hidden and is_instance_valid(mark.source) and PilsalShape.made(PilsalRange.kind_of(mark.source)):
		return  # 새 모양 필살: 살 곳에도 떨어질 것이라 안 떨어뜨린다 (종이가 친다)
	if not _dropping and mark != null and mark.time_left() <= d.fall_time:
		drop(mark.time_left())
	if _hit_t < INF:
		_hit_t += delta
		if _hit_t > d.stay + d.fade:
			queue_free()
			return
	_left = minf(_left + delta, 0.1)
	while _left >= STEP and _dropping:
		_left -= STEP
		for u in nuts:
			u.step(STEP, d)
	_place()
	queue_redraw()


func _place() -> void:
	var g := _ground.multimesh
	var a := _air.multimesh
	var gn := 0
	var an := 0
	var alpha := 1.0 - clampf((_hit_t - d.stay) / d.fade, 0.0, 1.0) if _hit_t < INF else 1.0
	for u in nuts:  # 그늘 먼저: 높을수록 넓고 옅게
		if u.wait > 0.0:
			continue
		var far := clampf(u.z / d.height, 0.0, 1.0)
		g.set_instance_transform_2d(gn, Transform2D(0.0, Vector2.ONE * u.size * 2.5 * (1.0 + far), 0.0, u.at + Vector2(0.0, u.size * 0.42)))
		g.set_instance_custom_data(gn, Color(0, 0, 0, 0))
		g.set_instance_color(gn, Color(1, 1, 1, 0.55 * (1.0 - far * 0.75) * alpha))
		gn += 1
	for u in nuts:
		if u.wait > 0.0:
			continue
		var high := u.z > AIR
		var mm := a if high else g
		var i := an if high else gn
		mm.set_instance_transform_2d(i, Transform2D(0.0, Vector2.ONE * u.size * 2.5, 0.0, u.at + Vector2(0.0, -u.z)))
		mm.set_instance_custom_data(i, Color(u.axis.x, u.axis.y, u.axis.z, 1.0))
		mm.set_instance_color(i, Color(1, 1, 1, alpha))
		if high:
			an += 1
		else:
			gn += 1
	g.visible_instance_count = gn
	a.visible_instance_count = an


## 닿는 순간: 도토리 밑에서 양옆으로 갈라져 튀는 휜 획 둘 (먹 위에 밝은 결).
func _draw() -> void:
	var k := _hit_t / d.hit_time
	if k >= 1.0:
		return
	_brush.clear()
	var r := _radius * (0.45 + 0.75 * sqrt(k))
	for side: float in [-1.0, 1.0]:
		for lay: Array in [[1.0, d.ink], [0.42, d.flash]]:
			var pts := PackedVector2Array()
			var wide := PackedFloat32Array()
			var cols := PackedColorArray()
			for i in 9:
				var s := i / 8.0
				var ang := lerpf(0.5, -0.55, s) * side + (0.0 if side > 0.0 else PI)
				pts.append(Vector2.from_angle(ang) * Vector2(1.15, 0.7) * r + Vector2(0.0, 12.0))
				wide.append(d.hit_width * float(lay[0]) * (1.0 - k) * sin(PI * lerpf(0.05, 1.0, s)))
				cols.append(lay[1])
			_brush.ribbon(pts, wide, cols)
	_brush.flush(self)
