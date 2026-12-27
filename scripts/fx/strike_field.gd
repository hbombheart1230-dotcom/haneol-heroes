class_name StrikeField
extends Node2D
## 위험한 곳 전체가 살아 움직이는 필살 마지막 타 (33): 조각 수백 개를 굳을 때 한 번만 놓고, 떨어지고 솟고 삭는 것은 모두 셰이더가 남은 시간으로 셈한다
## (한 틀에 GDScript가 하는 일은 수 두 개 넘기기). 그리기 둘: 바닥(몸 아래)과 공중(몸 위). 대장마다 놓는 법(_lay)과 셰이더만 다르다.
## PilsalShapeFx가 만들고 거둔다 (굳음 creep · 침 play). 판정·때는 건드리지 않는다. 시뮬(GameTime.clock)에는 없음. 난수는 VfxRng.

const VIEW_HALF := Vector2(440.0, 720.0)  ## 카메라가 없을 때 놓는 자리의 반
const GROW := 110.0  ## 보이는 곳보다 이만큼 넓게 (내닫는 동안 카메라가 따라가는 몫)
const EDGE := 22.0  ## 살 곳 줄 앞에 남기는 틈 px
const FAR := -99.0  ## 다 지난 때 (안 그려짐)
const AIR_Z := 18
const LOOKS := ["res://data/vfx/pilsal/oshiwake_arrow_rain.tres", "res://data/vfx/pilsal/murongxi_snow_wall.tres", "res://data/vfx/pilsal/limanju_ice_rift.tres",
	"res://data/vfx/pilsal/kurushima_breaker.tres", "res://data/vfx/pilsal/galohan_herd.tres", "res://data/vfx/pilsal/jungnim_grove_cut.tres"]  ## 예열할 때 셰이더로 찾는 자료들

var d: StrikeFieldData
var kind := 0
var center := Vector2.ZERO
var dir := Vector2.DOWN
var exit := 200.0
var size := 0.0
var area := Rect2()  # 조각을 놓는 자리: 지금 보이는 곳 (펼친 폴드는 넓다)
var _last := 0.0  # 가장 늦은 조각의 늦음 초
var _e: WeakRef
var _t := 0.0
var _hit_at := 0.8
var _first_at := FAR
var _fell_at := -1.0
var _after := -1.0
var _rows: Array[Dictionary] = []  # {at, delay, size, lean, col}
var _mats: Array[ShaderMaterial] = []


static func start(e: Enemy, data: StrikeFieldData, to_strike: float) -> StrikeField:
	if e == null or data == null or GameTime.clock.is_valid() or not PilsalRange.active(e) or e.get_parent() == null:
		return null
	var v := data.make()
	var f := BossFrame.of(e)
	v._e = weakref(e)
	var seen := CameraView.rect(e.get_viewport()) if e.is_inside_tree() else Rect2()
	if seen.has_area():
		v.area = seen.grow(GROW)
	v.setup(data, PilsalRange.kind_of(e), e.get_meta(PilsalRange.CENTER), e.get_meta(PilsalRange.DIR), PilsalRange.exit_of(e), PilsalRange.size_of(e), to_strike,
		f.pilsal_range_first if f and f.pilsal_range_kind == PilsalRange.Kind.TWICE and to_strike > 0.0 else FAR)
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 몸 아래·바닥 위
	v.global_position = Vector2.ZERO
	return v


func setup(data: StrikeFieldData, k: int, c: Vector2, way: Vector2, out: float, wide: float, to_strike: float, first: float) -> void:
	d = data
	kind = k
	center = c
	dir = way.normalized()
	exit = out
	size = wide
	if not area.has_area():
		area = Rect2(center - VIEW_HALF, VIEW_HALF * 2.0)
	_hit_at = maxf(to_strike, 0.0)
	_first_at = first
	_lay()
	_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["at"].y < b["at"].y)  # 앞의 것이 위에
	_build()
	_push()


## 조각을 놓는다 (대장마다).
func _lay() -> void:
	pass


## 조각 하나의 그물 (대장마다): 꼭짓점 x = 가로 -1..1 + 4 × 부분 번호, y = 길이 0..1.
func _mesh() -> Mesh:
	return strips([1])


func _params(_m: ShaderMaterial) -> void:
	pass


## 자리가 살 곳에서 떨어진 정도: 조각이 살 곳 쪽으로 reach px 뻗어도 위험한 곳 안인가.
func fits(at: Vector2, reach: Vector2) -> bool:
	for p: Vector2 in [at, at + reach]:
		if not PilsalShape.inside(kind, center, dir, exit - EDGE, p, size + (EDGE if size > 0.0 else 0.0)):
			return false
	return true


## 화면을 덮는 칸들의 자리 (칸 안에서 어긋남).
func cells() -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := Vector2i((area.size / d.cell_px).ceil())
	for y in n.y:
		for x in n.x:
			var q := Vector2(x + 0.5 + VfxRng.range_f(-0.36, 0.36) + (0.25 if y % 2 else -0.25), y + 0.5 + VfxRng.range_f(-0.36, 0.36))
			out.append(area.position + q * d.cell_px)
	return out


func put(at: Vector2, delay: float, px: float, lean: float, col: Color) -> void:
	_last = maxf(_last, delay)
	_rows.append({"at": at, "delay": delay, "size": px, "lean": lean, "col": col})


## 부분마다 길이로 나눈 띠 하나 (segments = 부분별 마디 수).
static func strips(segments: Array) -> ArrayMesh:
	var v := PackedVector2Array()
	var idx := PackedInt32Array()
	for part in segments.size():
		var n := int(segments[part])
		if n <= 0:
			continue
		var from := v.size()
		for i in n + 1:
			v.append_array([Vector2(part * 4.0 - 1.0, float(i) / n), Vector2(part * 4.0 + 1.0, float(i) / n)])
			if i > 0:
				var o := from + i * 2
				idx.append_array([o - 2, o - 1, o + 1, o - 2, o + 1, o])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _build() -> void:
	var mm := _many(_rows, _mesh())
	_layer(mm, false)
	_layer(mm, true)


func _many(rows: Array[Dictionary], mesh: Mesh) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = rows.size()
	for i in rows.size():
		var r := rows[i]
		mm.set_instance_transform_2d(i, Transform2D(0.0, r["at"]))
		mm.set_instance_custom_data(i, Color(r["delay"], r["size"], r["lean"], VfxRng.f()))
		mm.set_instance_color(i, r["col"])
	return mm


## 그리기 한 번: 바닥(몸 아래) 또는 공중(몸 위).
func _layer(mm: MultiMesh, air: bool) -> void:
	var m := ShaderMaterial.new()
	m.shader = d.shader()
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	for k: String in ["hot", "core", "body", "deep", "ink"]:
		m.set_shader_parameter(k, d.palette.get(k))
	m.set_shader_parameter("air", air)
	m.set_shader_parameter("stay", d.stay)
	m.set_shader_parameter("fade", d.fade)
	_params(m)
	_mats.append(m)
	var n := MultiMeshInstance2D.new()
	n.multimesh = mm
	n.material = m
	if air:
		n.z_as_relative = false
		n.z_index = AIR_Z
	RenderingServer.canvas_item_set_custom_rect(n.get_canvas_item(), true, area)  # 셰이더가 옮기니 그물 크기로는 화면 밖인지 모른다
	add_child(n)


## 두 번의 침까지 남은 초 (음수 = 친 뒤): x 먼저, y 나중.
func due() -> Vector2:
	var one := FAR
	if _first_at > FAR:
		one = _fell_at - _t if _fell_at >= 0.0 else maxf(_first_at - _t, 0.004)
	return Vector2(one, -_after if _after >= 0.0 else maxf(_hit_at - _t, 0.004))


func _push() -> void:
	var left := due()
	for m in _mats:
		m.set_shader_parameter("due", left)


## 친다: 한가운데가 바로 지금 닿는다.
func strike() -> void:
	if _after >= 0.0:
		return
	_after = 0.0
	if Feedback.instance:
		Feedback.instance.add_trauma(Feedback.instance.feel.poise_trauma * d.shake)
	_push()


func _process(delta: float) -> void:
	_t += delta
	var e := _e.get_ref() as Enemy if _e else null
	if _after >= 0.0:
		_after += delta
		if _after > d.stay.y + d.fade + _last:
			queue_free()
			return
	elif e == null or not PilsalRange.active(e):  # 치기 전에 접혔다
		queue_free()
		return
	else:
		if _fell_at < 0.0 and e.has_meta(PilsalRange.FELL):
			_fell_at = _t
		if e.attack and e.attack.state == EnemyAttack.State.WINDUP and e.attack.has_meta(BossPilsalAnswer.ATTACK_MUST):
			_hit_at = _t + e.attack.windup_left()  # 늦춰 치면 (지옥 반 박자) 그만큼 늦게
	_push()


## 예열: 여러 개를 한 번에 그리는 길(MultiMesh)이라 네모로는 안 데워진다. 이 셰이더가 여기 것이면 true.
static func warm_shader(parent: Node, sh: Shader) -> bool:
	if not sh in [ArrowRain.SHADER, SnowWall.SHADER, IceRift.SHADER, WaveFront.SHADER, Stampede.SHADER, ScytheGrove.SHADER]:
		return false
	for path: String in LOOKS:
		var data := load(path) as StrikeFieldData  # 다 이미 전장 자료로 읽혀 있거나 아주 작다
		if data.shader() == sh:
			var v := data.make()
			v.setup(data, PilsalRange.Kind.HALF, Vector2.ZERO, Vector2.DOWN, 200.0, 0.0, 0.1, FAR)
			v._after = 0.05
			v._push()
			v.set_process(false)
			parent.add_child(v)
			return true
	return false
