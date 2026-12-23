class_name FoldPaper
extends Node2D
## 묵포공 '그림 폭 접기' (12-23 사용자 "효과 그림들 너무 다 덩어리들", 구루시마 사슬처럼 물건은 제 힘으로 움직이게): 예고 동안 띠 자리에
## 긴 그림 폭이 두 축으로 굴러 펼쳐져 가장자리가 들썩이고, 칠 때 두 쪽이 접힌 선으로 확 접혀 맞부딪친다. 접힘은 영웅 곁에서 양 끝으로 번진다.
## 영웅이 끌리는 쪽·시간(BossFold)이 곧 종이가 접히는 쪽·시간이다. 판정·예고는 BossMark 그대로.
## 종이 = 길이 따라 STATIONS마디, 마디마다 두 쪽의 각을 용수철로 (이웃 마디와 당김, 굽음은 도는 빠르기에 뒤처짐). 
## 그림이 아니라 그때그때 그리는 그물: 면마다 기울기로 밝기, 접힌 선의 그늘(fold_paper.gdshader), 바닥에 드리운 그늘. 수치는 FoldPaperData.

const STATIONS := 17
const CROSS := 4  ## 한 쪽의 폭 방향 칸
const DATA := preload("res://data/combat/fold_paper.tres")
const SHADER := preload("res://shaders/fold_paper.gdshader")

enum Phase { OPEN, FOLD, DROP }

var d: FoldPaperData = DATA
var mark: BossMark
var dir := Vector2.RIGHT
var across := Vector2.DOWN
var length := 1500.0
var half := 110.0
var phase := Phase.OPEN
var hero_s := 0.5
var _t := 0.0
var _u := 0.0  # 펼쳐진 몫
var _drop_from := 1.0
var _wind := 0.9
var _angle: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
var _spin: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
var _bend: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
var _grid: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]  # [쪽][마디 × (CROSS+1)]
var _front: Node2D  # 화면 앞쪽 종이 (영웅 발치 위)
var _ground: Node2D
var _faces: Array[Node2D] = []  # 쪽마다 면 (종이 셰이더)
var _brush := BrushRibbons.new()


static func attach(m: BossMark) -> FoldPaper:
	var host := m.get_parent()
	if host == null or GameTime.clock.is_valid():
		return null
	var f := FoldPaper.new()
	f.mark = m
	f.dir = m.dir
	f.across = m.dir.orthogonal()
	if f.across.y < 0.0:  # 1번 쪽이 늘 화면 앞쪽
		f.across = -f.across
	f.length = m.band_len()
	f.half = m.data.band_width * 0.5
	f._wind = maxf(m.source.attack.windup_left(), 0.3)
	for side in 2:
		f._angle[side].resize(STATIONS)
		f._spin[side].resize(STATIONS)
		f._bend[side].resize(STATIONS)
		f._grid[side].resize(STATIONS * (CROSS + 1))
	host.add_child(f)
	host.move_child(f, 0)  # 예고 띠와 몸 아래
	f.global_position = m.global_position
	return f


func _ready() -> void:
	_front = Node2D.new()
	_front.draw.connect(_draw_front)
	add_child(_front)
	_ground = Node2D.new()
	_ground.show_behind_parent = true  # 바닥 그늘이 맨 밑
	_ground.draw.connect(_shadow)
	add_child(_ground)
	for side in 2:
		var f := Node2D.new()
		f.show_behind_parent = true  # 면 위에 먹 그림·테
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("noise_tex", InkNoise.texture())
		m.set_shader_parameter("crease", d.crease)
		m.set_shader_parameter("ink", d.ink)
		f.material = m
		f.draw.connect(_face.bind(side))
		(self if side == 0 else _front).add_child(f)
		_faces.append(f)


## 칠 때 (BossMark._strike): 접는다.
func fold() -> void:
	phase = Phase.FOLD
	_front.z_index = 1  # 접힐 때만 영웅 발치 앞으로
	_t = 0.0
	_u = 1.0
	var p := mark.player if is_instance_valid(mark) else null
	if is_instance_valid(p):
		hero_s = clampf((p.global_position - global_position).dot(dir) / length + 0.5, 0.0, 1.0)
	var fb := Feedback.instance
	if fb:
		fb.play(&"w_scroll", 0.0, 0.8)
		fb.play(&"mat_blunt", 0.0, 1.3)
		fb.add_trauma(0.3, across)


func _process(delta: float) -> void:
	_t += delta
	match phase:
		Phase.OPEN:
			if not is_instance_valid(mark) or mark.struck or mark.is_queued_for_deletion():
				phase = Phase.DROP  # 예고가 끊김
				_drop_from = _u
				_t = 0.0
			else:
				var k := clampf(_t / (_wind * d.open_k), 0.0, 1.0)
				_u = 1.0 - pow(1.0 - k, 2.4)
		Phase.FOLD:
			if _t >= d.cover:
				_front.z_index = 0
			_u = 1.0 - pow(clampf((_t - d.held) / d.roll, 0.0, 1.0), 1.8)
		Phase.DROP:
			_u = _drop_from * (1.0 - clampf(_t / 0.22, 0.0, 1.0))
	if phase != Phase.OPEN and _u <= 0.01:
		queue_free()
		return
	var steps := clampi(ceili(delta / 0.0084), 1, 4)
	for i in steps:
		_spring(delta / steps)
	_shape()
	_ground.queue_redraw()
	for side in 2:
		(_faces[side].material as ShaderMaterial).set_shader_parameter("fold", clampf(_angle[side][int(hero_s * (STATIONS - 1))] / 1.3, 0.0, 1.0))
		_faces[side].queue_redraw()
	queue_redraw()
	_front.queue_redraw()


## 이 마디·쪽이 가려는 각 (라디안, 0 = 바닥에 누움).
func aim(side: int, s: float) -> float:
	if phase != Phase.FOLD:
		var near := smoothstep(0.7, 1.0, _t / _wind)  # 치기 직전 가장자리가 들린다
		return (0.05 + 0.2 * near) * (1.0 + 0.7 * sin(_t * 9.0 + s * 21.0 + side * 2.0))
	var t := _t - absf(s - hero_s) * d.spread * 2.0
	if t < 0.0:
		return 0.3
	var ripple := d.wave * sin(absf(s - hero_s) * TAU * d.wave_n - t * d.wave_speed) * exp(-d.wave_calm * t)
	if side == 0:
		return (d.back_angle if t < d.held else d.back_angle * 0.5) + ripple
	return (d.front_angle if t < d.clap else d.front_rest) + ripple * 0.7  # 앞쪽은 맞부딪친 뒤 다시 눕는다 (안의 영웅이 보이게)


func _spring(dt: float) -> void:
	var k := d.fold_k if phase == Phase.FOLD else d.soft_k
	var c := 2.0 * sqrt(k) * d.damp
	for side in 2:
		var a := _angle[side]
		var w := _spin[side]
		var b := _bend[side]
		for i in STATIONS:
			var pull := a[maxi(i - 1, 0)] + a[mini(i + 1, STATIONS - 1)] - 2.0 * a[i]
			w[i] += (k * (aim(side, float(i) / (STATIONS - 1)) - a[i]) - c * w[i] + d.couple * pull) * dt
			b[i] = lerpf(b[i], clampf(-w[i] * d.lag, -1.1, 1.1), 1.0 - exp(-d.catch_up * dt))  # 종이 끝은 뒤처졌다 따라온다
		for i in STATIONS:
			a[i] = clampf(a[i] + w[i] * dt, -0.05, 1.75)
		_angle[side] = a
		_spin[side] = w
		_bend[side] = b


func _shape() -> void:
	for side in 2:
		var out := across * (-1.0 if side == 0 else 1.0)
		var g := _grid[side]
		for i in STATIONS:
			var at := dir * length * (float(i) / (STATIONS - 1) - 0.5) * _u
			var o := i * (CROSS + 1)
			g[o] = at
			for j in range(1, CROSS + 1):
				var ang := _angle[side][i] + _bend[side][i] * (float(j) / CROSS - 0.35)
				at += (out * cos(ang) + Vector2(0.0, -d.lift) * sin(ang)) * half / CROSS
				g[o + j] = at
		_grid[side] = g


## 종이 위 자리 (s 길이 0~1, r 접힌 선 0 → 가장자리 1).
func on(side: int, s: float, r: float) -> Vector2:
	var x := clampf(s, 0.0, 1.0) * (STATIONS - 1)
	var i := mini(int(x), STATIONS - 2)
	var y := clampf(r, 0.0, 1.0) * CROSS
	var j := mini(int(y), CROSS - 1)
	var g := _grid[side]
	var n := CROSS + 1
	return g[i * n + j].lerp(g[(i + 1) * n + j], x - i).lerp(g[i * n + j + 1].lerp(g[(i + 1) * n + j + 1], x - i), y - j)


func _draw() -> void:
	_paint(self, 0)
	_rods()


func _draw_front() -> void:
	_paint(_front, 1)
	if phase == Phase.FOLD:
		_clap()


## 선 종이가 바닥에 드리우는 그늘 (빛 반대쪽으로, 높이만큼 길게).
func _shadow() -> void:
	_brush.clear()
	for side in 2:
		var at := PackedVector2Array()
		var wide := PackedFloat32Array()
		var col := PackedColorArray()
		for i in STATIONS:
			var tall := sin(clampf(_angle[side][i], 0.0, PI * 0.5)) * half
			at.append(_grid[side][i * (CROSS + 1)] + across * tall * 0.32)
			wide.append(14.0 + tall * 0.9)
			col.append(Color(0.0, 0.0, 0.0, 0.3))
		_brush.ribbon(at, wide, col)
	_brush.flush(_ground)


## 종이 면 하나 (side): 칸마다 면의 기울기로 밝기를 잰다. 보는 쪽에서 등을 돌리면 뒷면.
func _face(side: int) -> void:
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var n := CROSS + 1
	var out := -1.0 if side == 0 else 1.0
	for i in STATIONS:
		for j in n:
			var ang := _angle[side][i] + _bend[side][i] * (float(j) / CROSS - 0.35)
			var normal := Vector2(-sin(ang) * out, cos(ang))  # (폭 방향, 높이)
			var lit := 1.0 - d.shade * (1.0 - clampf(normal.dot(d.light), 0.0, 1.0))
			if side == 1 and ang > 0.62:  # 앞쪽이 서면 바깥(뒷면)이 보인다
				lit *= lerpf(1.0, d.back_lit, clampf((ang - 0.62) / 0.3, 0.0, 1.0))
			cols.append(Color(d.paper.r * lit, d.paper.g * lit, d.paper.b * lit))
			uvs.append(Vector2(i * length / (STATIONS - 1) / half / 2.0, float(j) / CROSS))
			if i > 0 and j > 0:
				var k := i * n + j
				idx.append_array([k - n - 1, k - n, k, k - n - 1, k, k - 1])
	RenderingServer.canvas_item_add_triangle_array(_faces[side].get_canvas_item(), idx, _grid[side], cols, uvs)


## 면 위의 먹 그림과 가장자리 테. 등을 돌린 앞쪽엔 그림이 안 보인다.
func _paint(c: CanvasItem, side: int) -> void:
	_brush.clear()
	if side == 0 or _angle[1][int(hero_s * (STATIONS - 1))] < 0.8:
		_vine(side)
	for line: Array in [[1.0, 5.0, d.ink], [0.9, 2.2, d.wood]]:
		var at := PackedVector2Array()
		var wide := PackedFloat32Array()
		var col := PackedColorArray()
		for i in STATIONS:
			at.append(on(side, float(i) / (STATIONS - 1), line[0]))
			wide.append(line[1])
			col.append(line[2])
		_brush.ribbon(at, wide, col)
	_brush.flush(c)


## 종이에 그려진 먹 넝쿨 (종이와 함께 휜다): 굽이지는 줄기와 넓은 붓 잎.
func _vine(side: int) -> void:
	var at := PackedVector2Array()
	var wide := PackedFloat32Array()
	var col := PackedColorArray()
	for i in 41:
		var s := i / 40.0
		at.append(on(side, s, 0.45 + 0.2 * sin(s * 31.0 + side * 1.7)))
		wide.append(5.0 + 2.5 * sin(s * 47.0))
		col.append(Color(d.ink, 0.85))
	_brush.ribbon(at, wide, col)
	for i in 14:
		var s := (i + 0.5) / 14.0
		var r := 0.45 + 0.2 * sin(s * 31.0 + side * 1.7)
		var turn := 1.0 if i % 2 == 0 else -1.0
		for blade in 3:  # 세 갈래 붓 잎
			var ds := (blade - 1) * 0.011 + 0.006
			var dr := turn * (0.34 - 0.1 * absf(blade - 1))
			_brush.ribbon(PackedVector2Array([on(side, s, r), on(side, s + ds * 0.6, r + dr * 0.55), on(side, s + ds, r + dr)]),
				PackedFloat32Array([3.0, 15.0, 0.0]), PackedColorArray([Color(d.ink, 0.8), Color(d.ink, 0.72), Color(d.ink, 0.6)]))


## 두 끝의 축: 구르며 벌어지고, 끝날 때 도로 말아 온다.
func _rods() -> void:
	_brush.clear()
	var thick := lerpf(46.0, 22.0, _u)  # 덜 풀렸을수록 굵게 말려 있다
	for end: float in [-0.5, 0.5]:
		var mid := dir * length * end * _u
		for lay: Array in [[1.0, thick + 6.0, d.ink], [0.98, thick, d.wood], [0.9, thick * 0.4, d.paper]]:
			_brush.ribbon(PackedVector2Array([mid - across * half * float(lay[0]) * 1.06, mid, mid + across * half * float(lay[0]) * 1.06]),
				PackedFloat32Array([lay[1], lay[1], lay[1]]), PackedColorArray([lay[2], lay[2], lay[2]]))
		for s: float in [-1.0, 1.0]:
			_brush.ribbon(PackedVector2Array([mid + across * half * s * 1.04, mid + across * half * s * 1.18]), PackedFloat32Array([thick * 0.8, thick * 0.5]), PackedColorArray([d.knob, d.wood]))
	_brush.flush(self)


## 맞부딪친 순간: 접힌 선을 따라 양쪽으로 튀는 짧은 먹 획.
func _clap() -> void:
	var t := _t / 0.26
	if t >= 1.0:
		return
	_brush.clear()
	for i in 12:
		var s := hero_s + (i - 5.5) * 0.034 * (1.0 + t)
		var way := (dir * signf(i - 5.5) * 0.8 + Vector2(0.0, -1.0)).normalized()
		var root := on(0, s, 0.95) + way * 70.0 * sqrt(t) * (0.6 + 0.4 * absf(sin(i * 2.1)))
		_brush.ribbon(PackedVector2Array([root, root + way * 22.0, root + way * 46.0 * (1.0 - t * 0.5)]), PackedFloat32Array([2.0, 11.0 * (1.0 - t), 0.0]), PackedColorArray([d.ink, d.ink, d.ink]))
	_brush.flush(_front)
