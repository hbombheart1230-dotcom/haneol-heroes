class_name GwQuakeGround
extends Node2D
## 정복자의 일격이 찍은 땅 (30, 사용자 12-25 "번개가 너무 많아서 일부러 지진만"): 맞는 넓이를 지진의 말로 보인다.
## 셋뿐이다: 판으로 갈라져 눌린 땅 · 바깥으로 밀려나는 낮은 흙먼지 · 들썩이는 흙덩이 몇. 노란빛·번개·고리 없음.
## 한 번 그리기 (그물 하나 + gw_quake_plate 셰이더). 도장(VfxDecals)과 적보다 아래. 그림뿐, 판정·피해는 ConquerorSkill.
## 쿵마다 beat(k): k 0 = 첫 쿵 → 1 = 쾅. 갈수록 멀리(쾅에 맞는 끝까지) 넓게 벌어진다. 시간은 게임 시간이라 멈칫에 같이 선다.

const SHADER := preload("res://shaders/gw_quake_plate.gdshader")
const HOLD := 0.55  ## 마지막 쿵 뒤 버티는 시간 (초)
const LIFE := 1.2   ## 마지막 쿵 뒤 다 사라지는 때
const SPREAD := 0.07  ## 갈라짐이 다음 끝까지 달리는 시간
const CLODS := [3, 4, 5, 7, 8]  ## 단계마다 흙덩이 수
const PUFFS := [3, 3, 7]  ## 박자마다 흙먼지 수 (첫 쿵, 가운데 쿵, 쾅)

var center := Vector2.ZERO
var reach := 0.0
var front := 0.0
var _from := 0.0
var _to := 0.0
var _open := 0.0
var _since := 0.0
var _ages := Vector3(-1, -1, -1)  # 박자(첫 쿵, 가운데, 쾅)마다 마지막으로 울린 뒤
var _born := Vector3(-1, -1, -1)  # 박자마다 처음 울린 뒤
var _clods := 3
var _heave_at := -1.0  # 이어 솟기 시작한 때 (_since), 아직이면 음수
var _heave_time := 0.0
var _rolling := false  # 솟음이 아니라 한 줄씩 밀려 나가는 물결 (번지는 땅)
var _lean_at := -1.0  # 판이 한 곳(옥새)으로 기울기 시작한 때
var _lean_time := 0.0
var _stay := 0.0  # 솟는 동안 더 버티는 시간 (그만둬도 남아서 천천히 걷힌다)


## 이 자리의 땅에 쿵 하나 (아직 남아 있으면 그 땅이 다시 울린다: 거듭 쿵·되찍기가 같은 금). fx가 없으면 아무 일도 안 한다.
static func stamp(fx: Node, at: Vector2, hit_reach: float, k: float, stage: int, clods: bool = true) -> GwQuakeGround:
	if fx == null or not fx.is_inside_tree():
		return null
	var decals := _decals()
	var host: Node = decals.get_parent() if decals else fx
	var g := find(fx, at, hit_reach)
	if g == null:
		g = GwQuakeGround.new()
		g.center = at
		g.reach = hit_reach
		g._dress(clampi(stage, 0, CLODS.size() - 1))
		if not clods:  # 정복자 완성: 땅이 스스로 솟으니 갈색 덩이는 없다 (12-26)
			g._clods = 0
		host.add_child(g)
		if decals:  # 도장보다 먼저 그린다
			g.z_as_relative = decals.z_as_relative
			g.z_index = decals.z_index
			host.move_child(g, decals.get_index())
		g.global_position = at
	g.beat(k)
	return g


static func _decals() -> Node2D:
	var f := Feedback.instance
	return f.decals if f and is_instance_valid(f.decals) and f.decals.is_inside_tree() else null


## 이 자리에 아직 남아 있는 땅 (없으면 null).
static func find(fx: Node, at: Vector2, hit_reach: float) -> GwQuakeGround:
	var decals := _decals()
	var host: Node = decals.get_parent() if decals else fx
	var g: GwQuakeGround = null
	for c in host.get_children():
		if c is GwQuakeGround and not c.is_queued_for_deletion() and c.center.is_equal_approx(at) and is_equal_approx(c.reach, hit_reach):
			g = c
	return g


## 갈라진 판이 가운데서 맞는 끝까지 time초에 걸쳐 이어 솟는다 (정복자 완성). 다 솟을 때까지 땅이 남는다.
func heave(time: float) -> void:
	_rolling = false
	_heave_at = _since
	_heave_time = maxf(time, 0.01)
	_stay = maxf(_heave_at + _heave_time - 0.3, 0.0)
	_show()


## 둘레의 판이 at(옥새가 박힌 자리)으로 time초에 걸쳐 기운다 (깊은 옥새).
func lean_to(at: Vector2, time: float) -> void:
	_lean_at = _since
	_lean_time = maxf(time, 0.01)
	_stay = maxf(time + 0.35, _stay)
	(material as ShaderMaterial).set_shader_parameter("sink_at", at - center)
	_show()


## 깔린 판이 안에서 밖으로 한 줄씩 들썩이며 time초에 걸쳐 밀려 나간다 (번지는 땅).
func ripple(time: float) -> void:
	heave(time)
	_rolling = true
	_show()


## 솟다가 그만둔다 (구역 넘기).
func calm() -> void:
	_heave_at = -1.0
	_show()


## 솟는 앞이 나간 데까지 (맞는 끝 = 1, 아직이면 음수).
func wave() -> float:
	return (_since - _heave_at) / _heave_time if _heave_at >= 0.0 else -1.0


## 판 시작 예열: 작게 한 번 그려 셰이더를 미리 짠다 (GwStorm.warm과 같은 자리).
static func warm(parent: Node) -> void:
	var g := GwQuakeGround.new()
	g.reach = 40.0
	g._dress(0)
	parent.add_child(g)
	g.beat(1.0)


func _dress(stage: int) -> void:
	_clods = CLODS[stage]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("reach", reach)
	m.set_shader_parameter("seed", VfxRng.f())
	m.set_shader_parameter("hold", HOLD)
	m.set_shader_parameter("power", 0.85 + 0.12 * stage)
	material = m


func beat(k: float) -> void:
	_lean_at = -1.0
	_rolling = false
	_heave_at = -1.0  # 같은 자리에 새로 내리찍으면 앞의 솟음은 끝
	_stay = 0.0
	_from = front
	_to = maxf(front, lerpf(0.55, 1.0, clampf(k, 0.0, 1.0)))
	_open = maxf(_open, lerpf(0.4, 1.0, clampf(k, 0.0, 1.0)))
	_since = 0.0
	var slot := 2 if k >= 1.0 else (0 if k <= 0.0 else 1)
	_ages[slot] = 0.0
	for i in slot + 1:  # 건너뛴 박자(타가 둘뿐이거나 하나)의 흙덩이도 이때 나온다
		if _born[i] < 0.0:
			_born[i] = 0.0
	_show()


func _process(delta: float) -> void:
	_since += delta
	for i in 3:
		if _ages[i] >= 0.0:
			_ages[i] += delta
		if _born[i] >= 0.0:
			_born[i] += delta
	if _since >= LIFE + _stay:  # 쾅이 안 와도 (구역 넘기) 옅어지며 사라진다
		queue_free()
		return
	_show()


func _show() -> void:
	front = lerpf(_from, _to, clampf(_since / SPREAD, 0.0, 1.0))
	var m := material as ShaderMaterial
	m.set_shader_parameter("front", front)
	m.set_shader_parameter("open", _open)
	m.set_shader_parameter("beat_age", _ages)
	m.set_shader_parameter("born", _born)
	m.set_shader_parameter("rest", _since)
	m.set_shader_parameter("wave", -1.0 if _rolling else wave())
	m.set_shader_parameter("ripple", wave() if _rolling else -1.0)
	m.set_shader_parameter("sink", clampf((_since - _lean_at) / _lean_time, 0.0, 1.0) if _lean_at >= 0.0 else 0.0)
	m.set_shader_parameter("hold", HOLD + _stay)


func _draw() -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	_poly(Vector2.ZERO, _box(Vector2.ONE * reach * 1.03), Color(0, 0, 0), pts, uvs, cols, idx)
	for slot in 3:
		var n: int = PUFFS[slot]
		for i in n:
			var way := Vector2.from_angle(TAU * (i + slot * 0.37 + VfxRng.range_f(-0.25, 0.25)) / n)
			var at := way * reach * (lerpf(0.34, 0.66, slot * 0.5) + VfxRng.range_f(-0.05, 0.05))
			_poly(at, _box(Vector2(58, 30)), Color(0.25, VfxRng.f(), slot * 0.5), pts, uvs, cols, idx)
	for i in _clods:
		_clod(i, pts, uvs, cols, idx)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)


## 흙덩이 하나: 모난 윗면과 그 아래 어두운 옆면. 도장(반 130px)과 영웅을 비켜 바깥쪽에.
func _clod(i: int, pts: PackedVector2Array, uvs: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array) -> void:
	var at := Vector2.from_angle(TAU * (i + VfxRng.range_f(-0.3, 0.3)) / _clods + 0.5) * reach * VfxRng.range_f(0.62, 0.84)
	var half := VfxRng.range_f(14.0, 27.0)
	var top := PackedVector2Array()
	var sides := 6
	for j in sides:
		var a := TAU * (j + VfxRng.range_f(-0.28, 0.28)) / sides
		top.append(Vector2(cos(a), sin(a) * 0.58) * half * VfxRng.range_f(0.72, 1.1))
	var body := PackedVector2Array(top)  # 옆면 = 윗면을 아래로 민 그림 (윗면이 그 위를 덮는다)
	for j in sides:
		if top[j].y > 0.0:
			body[j] = top[j] + Vector2(-top[j].x * 0.12, half * 0.55)
	var c := Color(0.75, VfxRng.f(), 0.5 if i % 3 == 0 else 1.0)
	_poly(at, body, c, pts, uvs, cols, idx)
	c.r = 0.5
	_poly(at, top, c, pts, uvs, cols, idx)


static func _box(half: Vector2) -> PackedVector2Array:
	return PackedVector2Array([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])


static func _poly(at: Vector2, shape: PackedVector2Array, c: Color, pts: PackedVector2Array, uvs: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array) -> void:
	var n := pts.size()
	for p in shape:
		pts.append(at + p)
		uvs.append(p)
		cols.append(c)
	for j in range(1, shape.size() - 1):
		idx.append_array([n, n + j, n + j + 1])
