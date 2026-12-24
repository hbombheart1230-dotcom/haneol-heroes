class_name PilsalPaper
extends Node2D
## 묵포공 필살의 마지막 타 (12-23, 판정 PilsalRange.Kind.FOLD): 굳은 순간부터 커다란 그림 폭 셋이 한 폭씩 접혀 넘어온다 — 탁, 탁, 마지막 폭은
## 머리 위에 서서 그늘을 드리우다가 치는 바로 그때 줄까지 내리친다. 하나는 영웅이 있던 쪽에서 골목 어귀까지, 둘은 골목 양옆에서. 골목만 바닥이 남는다.
## 종이가 닿는 줄 = PilsalShape.edges와 같은 셈 (어귀 exit, 양옆 size). 어느 때도 종이는 골목 안으로 넘어오지 않는다 (마디마다 줄에서 멈춤).
## 치기 전에는 몸과 예고(z 2) 아래. 수치는 PilsalPaperData.
## 그물(면·먹 그림)은 한 번만 만들고 (meshes, 판 시작에 예열), 휘고 넘어가는 자리는 꼭짓점 셰이더가 셈한다 (S20 12-23: 매 틀 50ms). 여기선 때와 굽음만.

const DATA := preload("res://data/combat/pilsal_paper.tres")
const FACE := preload("res://shaders/pilsal_paper.gdshader")
const INK := preload("res://shaders/pilsal_paper_ink.gdshader")
const STATIONS := 31  ## 줄을 따라 점 수
const CROSS := 5  ## 폭이 휘는 마디 (셰이더와 같음)
const ROWS := 7  ## 면 그물의 폭 방향 칸: 마디보다 잘게 (큰 얼룩을 점에서 읽으므로)
const REACH := Rect2(-3000, -3000, 6000, 6000)  ## 그물 자리는 셰이더가 옮기므로 잘리지 않게 넉넉히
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
static var _meshes: Array[ArrayMesh] = []  # [면, 먹 그림] (판을 넘어 쥔다)
var _mats: Array[ShaderMaterial] = []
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
	for k in 2:
		var m := ShaderMaterial.new()
		m.shader = [FACE, INK][k]
		_mats.append(m)
		var node := MeshInstance2D.new()
		node.mesh = meshes()[k]
		node.material = m
		RenderingServer.canvas_item_set_custom_rect(node.get_canvas_item(), true, REACH)
		add_child(node)
	_put("dir", dir)
	_put("span", Vector4(exit, size, d.length, d.panel))
	_put("starts", _four(d.starts))
	_put("lands", _four(d.lands))
	_put("flap", Vector2(d.hang, d.slam))
	_put("spread", d.spread)
	_put("lift", d.lift)
	_put("lock_s", _lock)
	(get_child(2) as MeshInstance2D).texture = BrushRibbons.TEX
	for pair: Array in [["noise_tex", InkNoise.texture()], ["paper", d.paper], ["ink", d.ink], ["light", d.light], ["shade_back", Vector2(d.shade, d.back_lit)], ["crease", d.crease]]:
		_mats[0].set_shader_parameter(pair[0], pair[1])
	_pose()


func _put(key: StringName, v: Variant) -> void:
	for m in _mats:
		m.set_shader_parameter(key, v)


static func _four(a: PackedFloat32Array) -> Vector4:
	return Vector4(a[0], a[1], a[2], a[3])


## 이번 틀의 때와 굽음을 셰이더에.
func _pose() -> void:
	_put("now", _t)
	_put("bend", _four(_bend))
	_put("settled", 0.0 if phase == Phase.COME else 1.0)
	_put("ripple", Vector2(d.wave * exp(-d.calm * _after), _after * 30.0) if phase == Phase.SHUT else Vector2.ZERO)
	_put("pull", _gone() * d.panel * (d.lands.size() + 1.5))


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
	_pose()
	_shade.queue_redraw()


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


## 넘어오기 시작한 폭만 보인다. 바깥의 첫 폭은 처음부터 바닥에 누워 온다.
func _shown(i: int) -> bool:
	return i == 0 or _t > d.starts[i] * _lock


## 선 종이의 그늘: 바닥에서 종이 끝 바로 밑까지. 마지막 폭이 머리 위에 서면 줄까지 덮는다 (그늘도 줄에서 멈춤).
func _draw_shade() -> void:
	_brush.clear()
	var i := d.lands.size() - 1
	if phase == Phase.LEAVE or not _shown(i) or _after > 0.1:  # 다 덮였으면 그늘은 종이 밑: 안 그린다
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


## 그물 둘을 한 번만 만든다 (세모 합 1만 아래): 장 셋 × 폭 넷을 한데 (자리 부호는 pilsal_paper.gdshaderinc).
static func meshes() -> Array[ArrayMesh]:
	if _meshes.is_empty():
		_meshes = [_face_mesh(), _ink_mesh(DATA)]
	return _meshes


static func _face_mesh() -> ArrayMesh:
	var pts := PackedVector2Array()
	var idx := PackedInt32Array()
	var n := ROWS + 1
	var data: PilsalPaperData = DATA  # DATA.lands.size()라고 바로 쓰면 읽을 때 미리 셈하는데, 편집기에서는 자료 스크립트가 안 돌아 빈 값이라 깨진다 (가져오기 오류 132줄, 12-24)
	var lands := data.lands.size()
	for side in 3:
		for i in lands:
			var base := pts.size()
			for m in STATIONS:
				for j in n:
					pts.append(Vector2(m * 2.0 / (STATIONS - 1) - 1.0 + side * 4.0, float(j) / ROWS + i * 4.0))
					if m > 0 and j > 0:
						var k := base + m * n + j
						idx.append_array([k - n - 1, k - n, k, k - n - 1, k, k - 1])
	return _mesh_of(pts, PackedVector2Array(), PackedColorArray(), idx)


static func _mesh_of(pts: PackedVector2Array, uvs: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pts
	if not uvs.is_empty():
		a[Mesh.ARRAY_TEX_UV] = uvs
		a[Mesh.ARRAY_COLOR] = cols
	a[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh


## 종이에 그려진 먹 넝쿨과 접힌 끝의 먹 테: 편 종이(px)에 붓으로 그은 뒤 자리 부호로 바꾼다.
static func _ink_mesh(p: PilsalPaperData) -> ArrayMesh:
	var brush := BrushRibbons.new()
	for side in 3:
		for i in p.lands.size():
			var from := brush.points().size()
			_vine(brush, p, side + i)
			for lay: Array in [[6.0, p.ink], [2.4, p.gold]]:
				var line := PackedVector2Array()
				var wide := PackedFloat32Array()
				var col := PackedColorArray()
				for m in STATIONS:
					line.append(Vector2((float(m) / (STATIONS - 1) - 0.5) * p.length, p.panel))
					wide.append(lay[0])
					col.append(lay[1])
				brush.ribbon(line, wide, col)
			brush.recode(from, Vector2(2.0 / p.length, 1.0 / p.panel), Vector2(side, i) * 4.0)
	return _mesh_of(brush.points(), brush._uvs, brush._cols, brush._idx)


static func _vine(brush: BrushRibbons, p: PilsalPaperData, turn_of: int) -> void:
	var on := func(s: float, r: float) -> Vector2: return Vector2((clampf(s, 0.0, 1.0) - 0.5) * p.length, clampf(r, 0.0, 1.0) * p.panel)
	var line := PackedVector2Array()
	var wide := PackedFloat32Array()
	var col := PackedColorArray()
	for i in 49:
		var s := i / 48.0
		line.append(on.call(s, 0.5 + 0.2 * sin(s * 27.0 + turn_of * 1.7)))
		wide.append(7.0 + 3.0 * sin(s * 41.0))
		col.append(Color(p.ink, 0.85))
	brush.ribbon(line, wide, col)
	for i in 12:
		var s := (i + 0.5) / 12.0
		var r := 0.5 + 0.2 * sin(s * 27.0 + turn_of * 1.7)
		var way := 1.0 if i % 2 == 0 else -1.0
		for blade in 3:
			var ds := (blade - 1) * 0.016 + 0.008
			var dr := way * (0.3 - 0.08 * absf(blade - 1))
			brush.ribbon(PackedVector2Array([on.call(s, r), on.call(s + ds * 0.6, r + dr * 0.55), on.call(s + ds, r + dr)]),
				PackedFloat32Array([4.0, 22.0, 0.0]), PackedColorArray([Color(p.ink, 0.8), Color(p.ink, 0.72), Color(p.ink, 0.6)]))
