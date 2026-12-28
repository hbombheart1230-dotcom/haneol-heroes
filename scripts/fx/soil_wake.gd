class_name SoilWake
extends Node2D
## 끌려가는 몸이 헤집는 땅 (33, 갈로한 광폭 "올가미 끌고 달리기"): 두 발이 끌린 두 줄이 따라 이어지고, 흙먼지가 양옆으로 말려 오르고, 흙덩이가 튄다.
## 필살의 말발굽 먼지(stampede.gdshader)와 같은 셰이더: 말려 오르는 큰 먼지를 쓰되 세로로 끌리면 좌우로 굴러 나가게 튼다
## (뒤로만 뻗으면 나뭇가지, 누운 띠만이면 납작한 잎으로 읽혔다). 크기·사이·쪽이 고르지 않아 몇 초를 끌려도 되풀이가 없다. 그리기 둘 (고랑과 낮은 먼지 · 말리는 먼지와 흙덩이), 둘 다 몸 아래. 놓은 뒤에도 고랑이 마를 때까지 남는다. 난수는 VfxRng.

const SHADER := preload("res://shaders/stampede.gdshader")
const CELLS := 56
const NEVER := 99.0
const GAP := 13.0  ## 고랑 점 사이 px
const POINTS := 72
const WIDE := 34.0  ## 고랑 반 너비
const HOLD := 0.6  ## 고랑이 또렷한 초
const DRY := 1.1  ## 그 뒤 마르는 초
const DUST := Vector2(0.34, 1.2)  ## 먼지가 삭기 시작하는 때 · 다 삭는 때 (초)
const SPREAD := 66.0  ## 먼지가 다 밀려 나간 너비 px

var _t := 0.0
var _next := 0
var _many: MultiMesh
var _mats: Array[ShaderMaterial] = []
var _path: Array[Dictionary] = []  # {at, born, wide, far}
var _to_puff := 0.0
var _side := 1.0
var _phase := 0.0
var _step_at := Vector2.INF
var _done := -1.0
var _wide := WIDE
var _big := 1.0  # 먼지 크기 배율
var _body: Node2D  # 스스로 따라가는 몸 (follow)
var _left := 0.0
var _was := Vector2.INF
var _heading := Vector2.RIGHT
## 재질이 다른 땅 (SnowWake)이 바꾸는 값.
var _shader: Shader = SHADER
var _hold := HOLD
var _dry := DRY
var _dust := DUST
var _bank := 0.0  # 먼지 띠가 시작하는 자리 (고랑 반 너비의 몫)
var _rise := 0.34  # 먼지가 솟는 몫
var _far := 1.0  # 먼지 띠 너비 배율
var _thick := Vector2.ZERO  # 놓은 뒤 이 초까지 꽉 찬 획으로 이어졌다가, 이 초에 걸쳐 가라앉는다 (0 = 처음부터 가라앉은 채)
var _went := 0.0  # 몸이 마지막으로 달린 때


static func make(parent: Node, palette: FlowPaletteData) -> SoilWake:
	return _place(SoilWake.new(), parent, palette)


static func _place(w: SoilWake, parent: Node, palette: FlowPaletteData) -> SoilWake:
	if parent == null or palette == null or GameTime.clock.is_valid():
		w.free()
		return null
	w._build(palette)
	var at := slot(parent, SoilWake)
	parent.add_child(w)
	parent.move_child(w, at)
	w.global_position = Vector2.ZERO
	return w


## 몸 아래, 먼저 놓인 같은 것 바로 위 (순수). 늘 맨 밑이면 되돌아 달린 새 획이 가라앉은 옛 길에 덮인다.
static func slot(parent: Node, kind: Script) -> int:
	var at := 0
	for i in parent.get_child_count():
		if is_instance_of(parent.get_child(i), kind):
			at = i + 1
	return at


## 예열: 고랑·먼지 띠는 MultiMesh가 아닌 길로 그려 따로 데워야 한다 (걸리는 틀에 멈칫하지 않게).
static func warm(parent: Node) -> void:
	_warm(make(parent, FlowPaletteData.new()))


static func _warm(w: SoilWake) -> void:
	if w == null:
		return
	w.set_process(false)
	w._t = 0.3
	for i in 4:
		w._path.append({"at": Vector2(i * 20.0, 0.0), "born": 0.0, "far": i * 20.0})


func _build(palette: FlowPaletteData) -> void:
	_phase = VfxRng.f() * TAU
	for groove: bool in [true, false]:
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("noise_tex", InkNoise.texture())
		for k: String in ["hot", "core", "body", "deep", "ink"]:
			m.set_shader_parameter(k, palette.get(k))
		m.set_shader_parameter("groove", groove)
		_mats.append(m)
	material = _mats[0]
	_many = MultiMesh.new()
	_many.transform_format = MultiMesh.TRANSFORM_2D
	_many.use_colors = true
	_many.use_custom_data = true
	_many.mesh = StrikeField.strips([0, 14, 0, 1, 1, 1])  # Stampede의 큰 먼지와 흙덩이만
	_many.instance_count = CELLS
	for i in CELLS:
		_many.set_instance_custom_data(i, Color(NEVER, 1.0, 1.0, 0.0))
	var n := MultiMeshInstance2D.new()
	n.multimesh = _many
	n.material = _mats[1]
	RenderingServer.canvas_item_set_custom_rect(n.get_canvas_item(), true, Rect2(-20000, -20000, 40000, 40000))
	add_child(n)


## 말려 오르는 먼지 하나와 흙덩이 셋: at에서 way로 가는 발이 차 올린다.
func kick(at: Vector2, way: Vector2, px: float, big: float, late: float = 0.0) -> void:
	_many.set_instance_transform_2d(_next, Transform2D(0.0, at))
	_many.set_instance_custom_data(_next, Color(_t + late, px * _big, big, VfxRng.f()))
	_many.set_instance_color(_next, Color(fposmod(way.angle() / TAU, 1.0) * 0.99, VfxRng.f(), VfxRng.f(), 1.0))
	_next = (_next + 1) % CELLS


## 먼지가 제 쪽(_side)으로 굴러 나가게 튼 '가는 쪽' (순수). 가로로 끌리면 필살처럼 곧장 뒤로, 세로일수록 옆으로.
static func splay(way: Vector2, side: float) -> Vector2:
	var k := absf(way.y)
	return (way * lerpf(1.0, 0.2, k) - way.orthogonal() * side * k).normalized()


## 걸려 확 당겨지는 순간 (끊고 박차 나갈 때도): 양쪽으로 크게 하나씩, 작게 둘.
func burst(at: Vector2, way: Vector2) -> void:
	for i in 4:
		_side = -1.0 if i % 2 else 1.0
		kick(at + Vector2(VfxRng.range_f(-10.0, 10.0), VfxRng.range_f(-8.0, 14.0)), splay(way, _side), VfxRng.range_f(130.0, 172.0) if i < 2 else VfxRng.range_f(70.0, 100.0), VfxRng.range_f(0.9, 1.5), i * 0.03)


## 내닫는 몸을 seconds초 스스로 따라가며 간다 (갈다합 왕복 돌진 33): 떠날 때와 설 때 크게 걷어찬다. half = 갈린 길의 반 너비.
func follow(body: Node2D, way: Vector2, seconds: float, half: float, big: float) -> void:
	_body = body
	_left = seconds
	_wide = half
	_big = big
	_was = body.global_position
	_heading = way.normalized()
	burst(_was, way.normalized())


func _ride(delta: float) -> void:
	if not is_instance_valid(_body):
		done()
		return
	var at := _body.global_position
	var speed := (at - _was) / maxf(delta, 0.001)
	_was = at
	if speed.length() >= 60.0:
		_went = _t
	drag(at, speed)
	_left -= delta
	if _left <= 0.0:
		if _path.size() > 1 and _t - _went < 0.12:  # 가다 끊겨 이미 서 있었으면 늦게 터뜨리지 않는다
			burst(at, ((_path[-1]["at"] as Vector2) - (_path[0]["at"] as Vector2)).normalized())
		done()


## 끌리는 몸 (매 틀): 길을 잇고, 간 거리마다 흙덩이.
func drag(at: Vector2, speed: Vector2) -> void:
	if speed.length() < 60.0:
		return
	if _path.is_empty() or (_path[-1]["at"] as Vector2).distance_to(at) >= GAP:
		var gone := 0.0 if _path.is_empty() else (_path[-1]["at"] as Vector2).distance_to(at)
		var far := gone + (0.0 if _path.is_empty() else float(_path[-1]["far"]))
		_path.append({"at": at, "born": _t, "far": far})
		if _path.size() > POINTS:
			_path.remove_at(0)
		_to_puff -= GAP * maxf(floorf(gone / GAP), 1.0)  # 빠르면 한 틀에 여러 칸을 간다
	if _to_puff <= 0.0:
		_side = -_side if VfxRng.f() < 0.75 else _side
		_to_puff = VfxRng.range_f(18.0, 46.0)
		var way := speed.normalized()
		_heading = way
		var px := VfxRng.range_f(112.0, 158.0) if VfxRng.f() < 0.38 else VfxRng.range_f(62.0, 98.0)
		kick(at + way.orthogonal() * _side * VfxRng.range_f(0.0, 14.0), splay(way, _side), px, VfxRng.range_f(0.6, 1.3))


## 달리는 대장의 발: 걸음마다 좌우로.
func stride(at: Vector2, way: Vector2) -> void:
	if _step_at == Vector2.INF:
		_step_at = at
	if at.distance_to(_step_at) < 62.0:
		return
	_step_at = at
	_side = -_side
	kick(at + way.orthogonal() * _side * VfxRng.range_f(10.0, 22.0), splay(way, _side), VfxRng.range_f(76.0, 122.0), VfxRng.range_f(1.0, 1.5))


func done() -> void:
	if _done < 0.0:
		_done = _t


func _process(delta: float) -> void:
	_t += delta
	if _done < 0.0 and _left > 0.0:
		_ride(delta)
	if _done >= 0.0 and _t > _done + _hold + _dry:
		queue_free()
		return
	while not _path.is_empty() and _t - float(_path[0]["born"]) > _hold + _dry:
		_path.remove_at(0)
	_mats[1].set_shader_parameter("due", Vector2(StrikeField.FAR, -_t))
	queue_redraw()


## 먼지 띠가 옆으로 나간 너비 px (순수): 확 밀려 나가다 느려진다. 처음 당겨진 자리가 가장 넓고, 길이를 따라 들쭉날쭉하다.
static func spread(age: float, far: float, phase: float) -> float:
	var uneven := 1.0 + 0.2 * sin(far * 0.031 + phase) + 0.14 * sin(far * 0.0173 + phase * 2.7) + 0.4 * exp(-far / 70.0)
	return SPREAD * uneven * sqrt(clampf(far / 48.0, 0.0, 1.0)) * (1.0 - exp(-age * 5.0))  # 시작은 둥글게


## 아직 꽉 찬 몫 1 → 0: 몸이 가는 동안은 처음부터 끝까지 1.
func fresh() -> float:
	if _thick.y <= 0.0:
		return 0.0
	return 1.0 if _done < 0.0 else 1.0 - clampf((_t - _done - _thick.x) / _thick.y, 0.0, 1.0)


## 고랑 띠 하나 + 먼지 띠 둘 (한 번에). 색 = (삭은 몫, 빛 받는 몫, 0 고랑 · 1 먼지에서 꽉 찬 몫의 반만큼 안쪽, 고랑은 발밑 끝 흐림 · 먼지는 시작에서 자란 몫), UV = (걸어온 길이, 가로).
func _draw() -> void:
	var n := _path.size()
	if n < 2:
		return
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var full := fresh() * 0.49
	for band: int in [1, 2, 0]:  # 고랑이 먼지 위에
		for i in n:
			var p := _path[i]
			var at := p["at"] as Vector2
			var far := float(p["far"])
			var age := _t - float(p["born"])
			var side := ((_path[mini(i + 1, n - 1)]["at"] as Vector2) - (_path[maxi(i - 1, 0)]["at"] as Vector2)).orthogonal().normalized()
			if band == 0:
				var tip := side * _wide * (1.0 + 0.14 * sin(far * 0.027 + _phase))
				pts.append_array([at - tip, at + tip])
				uvs.append_array([Vector2(far, -1.0), Vector2(far, 1.0)])
				var col := Color(clampf((age - _hold) / _dry, 0.0, 1.0), 0.5 + 0.5 * side.dot(RopeStrand.LIGHT), full, clampf((n - 1 - i) / 2.0, 0.0, 1.0))
				cols.append_array([col, col])
			else:
				side *= 1.0 if band == 1 else -1.0
				var wide := spread(age, far, _phase + band * 1.9) * _far
				at += side * _wide * _bank
				pts.append_array([at, at + side * wide + Vector2(0.0, -_rise * wide)])
				uvs.append_array([Vector2(far + band * 700.0, 0.0), Vector2(far + band * 700.0, 1.0)])
				var col := Color(clampf((age - _dust.x) / (_dust.y - _dust.x), 0.0, 1.0), 0.5 + 0.5 * side.dot(RopeStrand.LIGHT), 1.0 - full, clampf(far / 120.0, 0.0, 1.0))
				cols.append_array([col, col])
			if i > 0:
				var k := pts.size() - 2
				idx.append_array([k - 2, k - 1, k + 1, k - 2, k + 1, k])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)
