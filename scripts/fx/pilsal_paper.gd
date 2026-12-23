class_name PilsalPaper
extends Node2D
## 묵포공 필살의 마지막 타 (12-23, 판정 PilsalRange.Kind.FOLD): 굳은 순간부터 커다란 그림 폭 셋이 한 폭씩 접혀 넘어온다 — 탁, 탁, 마지막 폭은
## 머리 위에 서서 그늘을 드리우다가 치는 바로 그때 줄까지 내리친다. 하나는 영웅이 있던 쪽에서 골목 어귀까지, 둘은 골목 양옆에서. 골목만 바닥이 남는다.
## 종이가 닿는 줄 = PilsalShape.edges와 같은 셈 (어귀 exit, 양옆 size). 어느 때도 종이는 골목 안으로 넘어오지 않는다 (마디마다 줄에서 멈춤).
## 치기 전에는 몸과 예고(z 2) 아래. 수치는 PilsalPaperData. 그물은 폭마다 STATIONS × CROSS, 셋을 한 번에 그린다.

const DATA := preload("res://data/combat/pilsal_paper.tres")
const SHADER := preload("res://shaders/fold_paper.gdshader")
const STATIONS := 19
const CROSS := 5
const LATE_SLAM := 0.05  ## 셈보다 먼저 치면 이만큼에 마저 내리친다

enum Phase { COME, SHUT, LEAVE }

var d: PilsalPaperData = DATA
var dir := Vector2.DOWN  # 골목이 뻗는 쪽
var exit := 185.0  # 가운데에서 어귀까지
var size := 110.0  # 골목 반 너비
var phase := Phase.COME
var _boss: WeakRef
var _lock := 0.8  # 굳은 때부터 치는 때까지
var _t := 0.0
var _after := 0.0  # 친 뒤, 또는 걷히기 시작한 뒤
var _covering := false
var _bend := PackedFloat32Array()  # 폭마다 굽음
var _bend_v := PackedFloat32Array()
var _was := PackedFloat32Array()
var _face: Node2D
var _shade: Node2D
var _brush := BrushRibbons.new()


static func make(e: Enemy, lock: float) -> PilsalPaper:
	if e.get_parent() == null or not PilsalRange.active(e) or GameTime.clock.is_valid():
		return null
	var v := PilsalPaper.new()
	v._boss = weakref(e)
	v._lock = maxf(lock, 0.05)
	v.dir = e.get_meta(PilsalRange.DIR)
	v.exit = PilsalRange.exit_of(e)
	v.size = PilsalRange.size_of(e)
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 몸 아래·바닥 위
	v.global_position = e.get_meta(PilsalRange.CENTER)
	return v


func _ready() -> void:
	var n := d.lands.size()
	_bend.resize(n)
	_bend_v.resize(n)
	_was.resize(n)
	_shade = Node2D.new()
	_shade.draw.connect(_draw_shade)
	add_child(_shade)
	_face = Node2D.new()
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("crease", d.crease)
	m.set_shader_parameter("ink", d.ink)
	m.set_shader_parameter("fold", 0.6)
	_face.material = m
	_face.draw.connect(_draw_face)
	add_child(_face)
	var top := Node2D.new()
	top.draw.connect(_draw_ink.bind(top))
	add_child(top)


## 치는 순간 (PilsalShapeFx.play). hit = 영웅이 접힌 종이 밑에 있다 (잠깐 덮는다).
func land(hit: bool) -> void:
	if phase != Phase.COME:
		return
	phase = Phase.SHUT
	_boss = null
	_after = 0.0
	_t = maxf(_t, _lock - LATE_SLAM)
	_covering = hit
	z_index = 1 if hit else 0
	var fb := Feedback.instance
	if fb:
		fb.play(&"w_scroll", 0.0, 0.6)
		fb.play(&"mat_blunt", 0.0, 0.7)
		fb.add_trauma(d.shake, dir)


## 치기 전에 필살이 접혔다 (PilsalRange.clear): 넘어오던 종이가 도로 걷힌다.
func let_go() -> void:
	if phase == Phase.COME:
		phase = Phase.LEAVE
		_after = 0.0


func _process(delta: float) -> void:
	if phase == Phase.COME:
		var e := _boss.get_ref() as Enemy if _boss else null
		if e == null or not PilsalRange.active(e):
			let_go()
	if phase == Phase.LEAVE:
		_after += delta
		if _after >= d.leave:
			queue_free()
			return
	else:
		var before := _t
		_t += delta
		if phase == Phase.COME:
			_t = minf(_t, _lock * 0.995)  # 치기를 기다린다
			for i in d.lands.size() - 1:
				if before < d.lands[i] * _lock and _t >= d.lands[i] * _lock and Feedback.instance:
					Feedback.instance.play(&"w_scroll", 0.0, 0.8 + 0.15 * i)
		else:
			_after += delta
			if _covering and _after >= d.cover:
				_covering = false
				z_index = 0
			if _after >= d.held:
				phase = Phase.LEAVE
						_after = 0.0
	_flex(delta)
	for c in get_children():
		(c as CanvasItem).queue_redraw()


## 폭 i가 넘어간 각 (0 = 바깥쪽 바닥에 누움, PI = 줄 쪽으로 넘어와 누움). t = 굳은 뒤 (초).
func turn(i: int, t: float) -> float:
	var k := t / _lock
	var a := d.starts[i]
	var b := d.lands[i]
	if i < d.lands.size() - 1:
		var u := clampf((k - a) / (b - a), 0.0, 1.0)
		return PI * u * u * (2.0 - u)  # 끝에서 가장 빠르다: 무게로 떨어진다
	var hit := b - d.slam
	if k < hit:
		var u := clampf((k - a) / (hit - a), 0.0, 1.0)
		return d.hang * (1.0 - pow(1.0 - u, 2.2))
	var s := clampf((k - hit) / d.slam, 0.0, 1.0)
	return lerpf(d.hang, PI, s * s)


## 종이 끝은 도는 빠르기에 뒤처졌다가 용수철로 따라와 출렁인다.
func _flex(delta: float) -> void:
	var steps := clampi(ceili(delta / 0.0084), 1, 5)
	var dt := delta / steps
	var c := 2.0 * sqrt(d.bend_k) * d.damp
	for i in d.lands.size():
		var now := turn(i, _t)
		var w := (now - _was[i]) / maxf(delta, 0.001)
		_was[i] = now
		var to := clampf(-w * d.lag, -d.bend_max, d.bend_max)
		for s in steps:
			_bend_v[i] += (d.bend_k * (to - _bend[i]) - c * _bend_v[i]) * dt
			_bend[i] += _bend_v[i] * dt


## 걷히는 몫 0~1.
func _gone() -> float:
	return pow(clampf(_after / d.leave, 0.0, 1.0), 1.7) if phase == Phase.LEAVE else 0.0


## 종이 장 셋 (0·1 골목 양옆, 2 영웅이 있던 쪽 — 맨 위에 덮인다): 접혀 닿는 줄의 가운데 · 줄에서 멀어지는 쪽.
func line_of(side: int) -> Vector2:
	return dir * exit if side == 2 else dir * (exit + d.length * 0.5) + out_of(side) * size


func out_of(side: int) -> Vector2:
	return -dir if side == 2 else dir.orthogonal() * (1.0 if side == 0 else -1.0)


func along_of(side: int) -> Vector2:
	return dir.orthogonal() if side == 2 else dir


## 줄을 따라 접힘이 번지는 차례 (0 먼저 ~ 1 나중): 영웅 앞 · 골목 어귀부터.
func late(side: int, s: float) -> float:
	return absf(s) if side == 2 else (s + 1.0) * 0.5


## 폭 i의 자리들: s = 줄을 따라 -1~1, 폭 방향 CROSS + 1점. [자리, 면의 각]을 채운다.
func rib(side: int, i: int, s: float, at: PackedVector2Array, ang: PackedFloat32Array) -> void:
	var out := out_of(side)
	var far := late(side, s)
	var hinge := d.panel * (d.lands.size() - i)
	var th := turn(i, _t - far * d.spread * _lock * (0.0 if phase != Phase.COME and i < d.lands.size() - 1 else 1.0))
	var pull := _gone() * d.panel * (d.lands.size() + 1.5)
	var root := line_of(side)
	var along := along_of(side) * s * d.length * 0.5
	var deep := hinge
	var high := 0.0
	var step := d.panel / CROSS
	var run := 0.0
	if phase == Phase.SHUT and i == d.lands.size() - 1:
		run = d.wave * sin(far * 16.0 - _after * 30.0) * exp(-d.calm * _after)
	for j in CROSS + 1:
		var a := clampf(th + (_bend[i] + run) * (float(j) / CROSS - 0.2) * 1.4, -0.1, PI + 0.3)
		if j > 0:
			deep += cos(a) * step
			high = maxf(high + sin(a) * step, 0.0)
		var p := root + out * (deep + pull) + Vector2(0.0, -high * d.lift)
		var u := (p - root).dot(out)
		if u < 0.0:  # 골목 안으로는 넘어오지 않는다
			p -= out * u
		at.append(p + along)
		ang.append(a)


## 넘어오기 시작한 폭만 보인다. 바깥의 첫 폭은 처음부터 바닥에 누워 온다.
func _shown(i: int) -> bool:
	return i == 0 or _t > d.starts[i] * _lock


func _draw_face() -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var n := CROSS + 1
	for side in 3:
		var out := out_of(side)
		for i in d.lands.size():
			if not _shown(i):
				continue
			var at := PackedVector2Array()
			var ang := PackedFloat32Array()
			for m in STATIONS:
				rib(side, i, m * 2.0 / (STATIONS - 1) - 1.0, at, ang)
			var base := pts.size()
			for m in STATIONS:
				for j in n:
					var a := ang[m * n + j]
					# 면의 기울기 (화면 아래쪽 몫, 높이): 넘어가면 뒷면이 위로 온다
					var up := Vector2(-sin(a) * out.y, cos(a))
					var lit := 1.0
					if up.y < 0.0:
						up = -up
						lit = d.back_lit if i % 2 == 1 else 1.0
					lit *= 1.0 - d.shade * (1.0 - clampf(up.dot(d.light), 0.0, 1.0))
					cols.append(Color(d.paper.r * lit, d.paper.g * lit, d.paper.b * lit))
					uvs.append(Vector2(m * d.length / (STATIONS - 1) / d.panel, float(j) / CROSS))
					if m > 0 and j > 0:
						var k := base + m * n + j
						idx.append_array([k - n - 1, k - n, k, k - n - 1, k, k - 1])
			pts.append_array(at)
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(_face.get_canvas_item(), idx, pts, cols, uvs)


## 선 종이의 그늘: 바닥에서 종이 끝 바로 밑까지. 마지막 폭이 머리 위에 서면 줄까지 덮는다 (그늘도 줄에서 멈춤).
func _draw_shade() -> void:
	_brush.clear()
	var i := d.lands.size() - 1
	if phase == Phase.LEAVE or not _shown(i):
		return
	var a := turn(i, _t)
	var deep := d.panel * (1.0 - clampf(a / d.hang, 0.0, 1.0) * 0.96)
	for side in 3:
		var out := out_of(side)
		var mid := line_of(side) + out * (d.panel + deep) * 0.5
		var w := d.panel - deep
		var o := along_of(side) * d.length * 0.5
		var c := Color(0.0, 0.0, 0.0, 0.34)
		_brush.ribbon(PackedVector2Array([mid - o, mid, mid + o]), PackedFloat32Array([w, w, w]), PackedColorArray([c, c, c]))
	_brush.flush(_shade)


## 종이에 그려진 먹 넝쿨 (종이와 함께 휜다) · 접힌 끝의 먹 테 · 치는 순간 줄에서 바깥으로 튀는 짧은 획.
func _draw_ink(c: CanvasItem) -> void:
	_brush.clear()
	var n := CROSS + 1
	for side in 3:
		for i in d.lands.size():
			if not _shown(i):
				continue
			var at := PackedVector2Array()
			var ang := PackedFloat32Array()
			for m in STATIONS:
				rib(side, i, m * 2.0 / (STATIONS - 1) - 1.0, at, ang)
			_vine(at, side + i)
			for lay: Array in [[6.0, d.ink], [2.4, d.gold]]:
				var line := PackedVector2Array()
				var wide := PackedFloat32Array()
				var col := PackedColorArray()
				for m in STATIONS:
					line.append(at[m * n + CROSS])
					wide.append(lay[0])
					col.append(lay[1])
				_brush.ribbon(line, wide, col)
		if phase == Phase.SHUT and _after < 0.26:
			_burst(side)
	_brush.flush(c)


func _on(at: PackedVector2Array, s: float, r: float) -> Vector2:
	var x := clampf(s, 0.0, 1.0) * (STATIONS - 1)
	var y := clampf(r, 0.0, 1.0) * CROSS
	var m := mini(int(x), STATIONS - 2)
	var j := mini(int(y), CROSS - 1)
	var n := CROSS + 1
	return at[m * n + j].lerp(at[(m + 1) * n + j], x - m).lerp(at[m * n + j + 1].lerp(at[(m + 1) * n + j + 1], x - m), y - j)


func _vine(at: PackedVector2Array, turn_of: int) -> void:
	var line := PackedVector2Array()
	var wide := PackedFloat32Array()
	var col := PackedColorArray()
	for i in 37:
		var s := i / 36.0
		line.append(_on(at, s, 0.5 + 0.2 * sin(s * 27.0 + turn_of * 1.7)))
		wide.append(7.0 + 3.0 * sin(s * 41.0))
		col.append(Color(d.ink, 0.85))
	_brush.ribbon(line, wide, col)
	for i in 12:
		var s := (i + 0.5) / 12.0
		var r := 0.5 + 0.2 * sin(s * 27.0 + turn_of * 1.7)
		var way := 1.0 if i % 2 == 0 else -1.0
		for blade in 3:
			var ds := (blade - 1) * 0.016 + 0.008
			var dr := way * (0.3 - 0.08 * absf(blade - 1))
			_brush.ribbon(PackedVector2Array([_on(at, s, r), _on(at, s + ds * 0.6, r + dr * 0.55), _on(at, s + ds, r + dr)]),
				PackedFloat32Array([4.0, 22.0, 0.0]), PackedColorArray([Color(d.ink, 0.8), Color(d.ink, 0.72), Color(d.ink, 0.6)]))


## 종이가 바닥을 친 자리: 줄 안쪽(위험한 쪽)에서 비껴 튀는 짧은 먹 획.
func _burst(side: int) -> void:
	var k := _after / 0.26
	var out := out_of(side)
	for i in 16:
		var s := (i - 7.5) / 7.5
		var at := s * 420.0 if side == 2 else (s + 1.0) * 420.0 - d.length * 0.5
		var root := line_of(side) + along_of(side) * at + out * (14.0 + 70.0 * sqrt(k) * (0.5 + 0.5 * absf(sin(i * 2.3))))
		var way := (out + along_of(side) * signf(s) * 0.7).normalized()
		_brush.ribbon(PackedVector2Array([root, root + way * 26.0, root + way * 58.0 * (1.0 - k * 0.5)]), PackedFloat32Array([2.0, 13.0 * (1.0 - k), 0.0]), PackedColorArray([d.ink, d.ink, d.ink]))
